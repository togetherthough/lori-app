# Proximity notifications

When someone files a report, users who saved a favourite place within 50 km of it get a push notification.

## Flow

```
1. App inserts a row into `reports` (incident_location = PostGIS point)
2. AFTER INSERT trigger handle_new_report_for_notification() calls the
   send-proximity-notification Edge Function through pg_net, and logs to
   notification_trigger_logs
3. The Edge Function reads every row in favourite_places, measures the
   distance (Haversine) and keeps the places within 50 km
4. For each match it looks up the owner's profiles.fcm_token and sends
   a message through FCM HTTP v1, authenticated with the service account
5. The device shows the notification: Android displays it in the
   background, and flutter_local_notifications shows it in the foreground
```

After inserting a report, the app also invokes `send-notification-from-app`. That function uses the retired legacy FCM API, so it no longer sends anything.

## Data

| Table | Relevant columns |
|---|---|
| `reports` | `incident_location` (geography point), `type`, `description`, `status`, `timestamp`, `categories` |
| `favourite_places` | `user_id`, `name`, `latitude`, `longitude` |
| `profiles` | `id` (= `auth.users.id`), `fcm_token` |
| `notification_trigger_logs` | `log_message`, `metadata`, `created_at` |

A profile row is created automatically for every new user (trigger `on_auth_user_created`). RLS lets each user read, insert and update only their own profile.

## FCM token handling (app side)

- `lib/app/services/notification_service.dart` gets the FCM token at startup, listens for foreground messages and taps, and stores received notifications locally.
- `AuthRepositoryImpl.updateFcmToken()` saves the token with an **upsert**, so it works even if the profile row doesn't exist yet.
- `AuthProvider` refreshes the token after login, because a token saved before sign-in has no user to attach to.

## Testing

1. Sign in on a device or emulator and add a favourite place.
2. Check that the token was saved:

   ```sql
   select au.email, p.fcm_token is not null as has_token
   from auth.users au
   left join public.profiles p on p.id = au.id
   where au.email = 'your-email@example.com';
   ```

3. File a report near that place from the app, or insert one in the SQL editor (longitude first in `POINT`):

   ```sql
   insert into public.reports (type, incident_location, description, status, timestamp, categories)
   values ('suspicious_activity', ST_GeogFromText('POINT(<lon> <lat>)'),
           'Notification test ' || now()::text, 'pending', now(), array['test']::text[]);
   ```

## Debugging

Check each stage in order.

**Did the trigger fire?**

```sql
select created_at, log_message, metadata
from public.notification_trigger_logs
order by created_at desc
limit 10;
```

**What did the Edge Function return?**

```sql
select id, created, status_code, content::text
from net._http_response
order by created desc
limit 10;
```

**What happened inside the function?** Open the Supabase dashboard → Edge Functions → `send-proximity-notification` → Logs. A successful run logs `Processing new report ID`, the distance to each place, `FCM token found for user …`, `FCM Response status: 200`.

### Common causes

| Symptom | Likely cause |
|---|---|
| No rows in `notification_trigger_logs` | Trigger missing; run `npx supabase db push` |
| `net._http_response` shows 404 | Wrong `project_url` Vault secret (see docs/SETUP.md) |
| `No FCM token found for user` | Profile has no token: sign in again and wait a few seconds |
| Place is never in range | `favourite_places.latitude/longitude` is null |
| `FIREBASE_PROJECT_ID or FIREBASE_SERVICE_ACCOUNT_KEY not set` | Edge Function secrets missing |
| FCM returns 401/403 | Wrong or revoked service-account key, or a service account from a different Firebase project |

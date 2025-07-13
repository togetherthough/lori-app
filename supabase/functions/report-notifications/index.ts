import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Haversine formula to calculate distance between two lat/lon points in km
function getDistance(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const R = 6371; // Radius of the Earth in km
  const dLat = (lat2 - lat1) * (Math.PI / 180);
  const dLon = (lon2 - lon1) * (Math.PI / 180);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(lat1 * (Math.PI / 180)) * Math.cos(lat2 * (Math.PI / 180)) *
    Math.sin(dLon / 2) * Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

serve(async (req) => {
  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: req.headers.get('Authorization')! } } }
    );

    const { record: newReport } = await req.json();

    if (!newReport || !newReport.latitude || !newReport.longitude) {
      return new Response('Missing report data', { status: 400 });
    }

    const { data: favouritePlaces, error: placesError } = await supabaseClient
      .from('favourite_places')
      .select('id, user_id, latitude, longitude');

    if (placesError) {
      throw placesError;
    }

    if (!favouritePlaces) {
      return new Response('No favourite places found', { status: 200 });
    }

    for (const place of favouritePlaces) {
      const distance = getDistance(
        newReport.latitude,
        newReport.longitude,
        place.latitude,
        place.longitude
      );

      if (distance <= 1) { // 1km radius
        console.log(`Report ${newReport.id} is within 1km of favourite place ${place.id} for user ${place.user_id}.`);

        // Fetch the user's profile to get their FCM token
        const { data: userProfile, error: profileError } = await supabaseClient
          .from('profiles')
          .select('fcm_token')
          .eq('id', place.user_id)
          .single();

        if (profileError) {
          console.error(`Error fetching profile for user ${place.user_id}:`, profileError);
          continue; // Continue to the next favorite place
        }

        const fcmToken = userProfile?.fcm_token;

        if (fcmToken) {
          console.log(`FCM token found for user ${place.user_id}. Sending notification.`);
          const serverKey = Deno.env.get('FCM_SERVER_KEY');
          const fcmUrl = 'https://fcm.googleapis.com/fcm/send';

          const notificationPayload = {
            to: fcmToken,
            notification: {
              title: 'Suspicious Activity Nearby',
              body: `A new report has been submitted near one of your favorite places.`,
            },
            data: {
              reportId: newReport.id,
            },
          };

          try {
            const response = await fetch(fcmUrl, {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'Authorization': `key=${serverKey}`,
              },
              body: JSON.stringify(notificationPayload),
            });

            if (response.ok) {
              console.log(`Successfully sent notification to user ${place.user_id}`);
            } else {
              const errorBody = await response.text();
              console.error(`Failed to send notification to user ${place.user_id}. Status: ${response.status}, Body: ${errorBody}`);
            }
          } catch (e) {
            console.error('Error sending FCM message:', e);
          }
        } else {
          console.log(`No FCM token found for user ${place.user_id}.`);
        }
      }
    }

    return new Response(JSON.stringify({ success: true }), {
      headers: { 'Content-Type': 'application/json' },
      status: 200,
    });
  } catch (err) {
    return new Response(String(err?.message ?? err), { status: 500 });
  }
});

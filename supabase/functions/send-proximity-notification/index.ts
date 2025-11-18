import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { corsHeaders } from '../_shared/cors.ts'
import { GoogleAuth } from 'npm:google-auth-library@^9'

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


Deno.serve(async (req) => {
  // This is a webhook, so we need to handle the OPTIONS pre-flight request
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // This log confirms the function has started.
    console.log('send-proximity-notification function invoked.');

    console.log('Function invoked. Attempting to process request.');

    const requestBody = await req.json();

    // The request body is the new report object directly from the database trigger.
    const newReport = requestBody;

    // Check for required environment variables before creating the client.
    // Prefer custom env vars (PROJECT_URL, SERVICE_ROLE_KEY) because names starting with SUPABASE_ are
    // reserved and cannot be set via `supabase secrets set`.
    const supabaseUrl = Deno.env.get('PROJECT_URL') ?? Deno.env.get('SUPABASE_URL');
    const serviceKey = Deno.env.get('SERVICE_ROLE_KEY') ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

    console.log(`Supabase URL is present: ${!!supabaseUrl}`);
    console.log(`Service Role Key is present: ${!!serviceKey}`);

    if (!supabaseUrl || !serviceKey) {
      console.error('CRITICAL: Supabase environment variables are missing.');
      return new Response('Server configuration error', { status: 500 });
    }

    // Create a Supabase client with the service role key to bypass RLS
    const supabaseAdminClient = createClient(supabaseUrl, serviceKey);

    // For webhooks, the location data is inside the 'incident_location' field as a string 'POINT(lon lat)'
    if (!newReport || !newReport.incident_location) {
      console.error('Webhook payload did not contain a valid incident_location.');
      return new Response('Missing incident_location data', { status: 400 });
    }

    // Extract latitude and longitude from the POINT string
    const pointRegex = /POINT\(([-\d.]+) ([-\d.]+)\)/;
    const match = newReport.incident_location.match(pointRegex);

    if (!match) {
      console.error('Could not parse incident_location:', newReport.incident_location);
      return new Response('Invalid incident_location format', { status: 400 });
    }

    const longitude = parseFloat(match[1]);
    const latitude = parseFloat(match[2]);

    if (isNaN(latitude) || isNaN(longitude)) {
      console.error('Request did not contain valid report data.');
      return new Response('Missing report data', { status: 400 });
    }

    console.log(`Processing new report ID: ${newReport.id}`);

    const { data: favouritePlaces, error: placesError } = await supabaseAdminClient
      .from('favourite_places')
      .select('id, user_id, latitude, longitude');

    if (placesError) {
      console.error('Error fetching favourite places:', placesError);
      throw placesError;
    }

    if (!favouritePlaces || favouritePlaces.length === 0) {
      console.log('No favourite places found in the database. Exiting.');
      return new Response('No favourite places found', { status: 200 });
    }

    console.log(`Checking ${favouritePlaces.length} favourite places for proximity...`);
    
    for (const place of favouritePlaces) {
      const distance = getDistance(
        latitude,
        longitude,
        place.latitude,
        place.longitude
      );

      console.log(`Place "${place.name}" for user ${place.user_id}: distance = ${distance.toFixed(2)}km`);

      // Check if the report is within a 50km radius
      if (distance <= 50) { 
        console.log(`✅ Report ${newReport.id} is within 50km of place ${place.id} for user ${place.user_id}.`);

        // Fetch the user's FCM token
        const { data: userProfiles, error: profileError } = await supabaseAdminClient
          .from('profiles')
          .select('fcm_token')
          .eq('id', place.user_id);

        if (profileError) {
          console.error(`Error fetching profile for user ${place.user_id}:`, profileError);
          continue; // Skip to the next favorite place
        }

        // Check if user profile exists
        if (!userProfiles || userProfiles.length === 0) {
          console.log(`No profile found for user ${place.user_id}. Skipping notification.`);
          continue;
        }

        const fcmToken = userProfiles[0]?.fcm_token;

        if (fcmToken) {
          console.log(`FCM token found for user ${place.user_id}. Sending notification.`);
          const firebaseProjectId = Deno.env.get('FIREBASE_PROJECT_ID');
          let serviceAccountKey = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_KEY');
          const serviceAccountKeyBase64 = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_KEY_BASE64');
          
          // Try base64 encoded version first
          if (serviceAccountKeyBase64) {
            try {
              const decoded = atob(serviceAccountKeyBase64);
              serviceAccountKey = decoded;
              console.log('Using base64 encoded service account key');
            } catch (e) {
              console.error('Failed to decode base64 service account key:', e);
            }
          }
          
          if (!firebaseProjectId || !serviceAccountKey) {
            console.error('❌ FIREBASE_PROJECT_ID or FIREBASE_SERVICE_ACCOUNT_KEY not set!');
            console.error('Set these via: npx supabase secrets set FIREBASE_PROJECT_ID="..." FIREBASE_SERVICE_ACCOUNT_KEY_BASE64="..."');
            continue;
          }

          try {
            // Log first 100 chars of service account key for debugging
            console.log(`Service account key preview: ${serviceAccountKey.substring(0, 100)}...`);
            
            // Parse service account credentials
            const credentials = JSON.parse(serviceAccountKey);
            
            // Initialize GoogleAuth with service account
            const auth = new GoogleAuth({
              credentials,
              scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
            });

            // Get access token
            console.log('Getting OAuth2 access token...');
            const client = await auth.getClient();
            const accessToken = await client.getAccessToken();

            if (!accessToken.token) {
              console.error('❌ Failed to get access token');
              continue;
            }

            // FCM v1 API endpoint
            const fcmUrl = `https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`;

            const message = {
              message: {
                token: fcmToken,
                notification: {
                  title: 'Suspicious Activity Nearby',
                  body: `A new report has been submitted near one of your favorite places.`,
                },
                data: {
                  reportId: newReport.id,
                },
                android: {
                  priority: 'high',
                },
              },
            };

            console.log(`Sending FCM v1 request to: ${fcmUrl}`);

            const response = await fetch(fcmUrl, {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${accessToken.token}`,
              },
              body: JSON.stringify(message),
            });

            console.log(`FCM Response status: ${response.status}`);
            
            if (response.ok) {
              const responseBody = await response.json();
              console.log(`✅ Successfully sent notification to user ${place.user_id}`);
              console.log(`FCM Response:`, JSON.stringify(responseBody));
            } else {
              const errorBody = await response.text();
              console.error(`❌ Failed to send notification. Status: ${response.status}, Body: ${errorBody}`);
            }
          } catch (e) {
            console.error('❌ Error sending FCM message:', e);
          }
        } else {
          console.log(`No FCM token found for user ${place.user_id}.`);
        }
      }
    }

    return new Response('ok', { headers: corsHeaders });
  } catch (e) {
    console.error('An unexpected error occurred. Logging raw error object:');
    console.error(e);

    let errorMessage = 'An unknown error occurred';
    if (e instanceof Error) {
      errorMessage = e.message;
    }

    return new Response(`Error processing request: ${errorMessage}`, { status: 500 });
  }
});

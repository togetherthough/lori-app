import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Helper function to calculate distance between two lat/lon points.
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
  console.log('send-notification-from-app function invoked.');

  try {
    const { report } = await req.json();

    if (!report) {
      return new Response(JSON.stringify({ error: 'Missing report data in request body.' }), {
        status: 400,
        headers: { 'Content-Type': 'application/json' },
      });
    }

    const PROJECT_URL = Deno.env.get('PROJECT_URL');
    const SERVICE_ROLE_KEY = Deno.env.get('SERVICE_ROLE_KEY');
    const FCM_SERVER_KEY = Deno.env.get('FCM_SERVER_KEY');

    if (!PROJECT_URL || !SERVICE_ROLE_KEY || !FCM_SERVER_KEY) {
      console.error('Missing one or more required environment variables.');
      return new Response(JSON.stringify({ error: 'Server configuration error.' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      });
    }

    const supabaseAdmin = createClient(PROJECT_URL, SERVICE_ROLE_KEY);

    const reportLocationParts = report.incident_location.match(/POINT\(([-\d\.]+) ([-\d\.]+)\)/);
    const reportLon = parseFloat(reportLocationParts[1]);
    const reportLat = parseFloat(reportLocationParts[2]);

    const { data: favoritePlaces, error: placesError } = await supabaseAdmin
      .from('favourite_places')
      .select('*, profiles(id, fcm_token)');

    if (placesError) {
      console.error('Error fetching favorite places:', placesError);
      throw placesError;
    }

    const notifications = [];
    for (const place of favoritePlaces) {
      const placeLocationParts = place.location.match(/POINT\(([-\d\.]+) ([-\d\.]+)\)/);
      const placeLon = parseFloat(placeLocationParts[1]);
      const placeLat = parseFloat(placeLocationParts[2]);

      const distance = getDistance(reportLat, reportLon, placeLat, placeLon);

      if (distance <= place.proximity_radius_km) {
        if (place.profiles && place.profiles.fcm_token) {
          notifications.push({
            to: place.profiles.fcm_token,
            notification: {
              title: 'Suspicious Activity Alert',
              body: `A new report has been filed near your saved place: ${place.name}`,
            },
          });
        }
      }
    }

    for (const notification of notifications) {
      await fetch('https://fcm.googleapis.com/fcm/send', {
        method: 'POST',
        headers: {
          'Authorization': `key=${FCM_SERVER_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(notification),
      });
    }

    return new Response(JSON.stringify({ success: true, notifications_sent: notifications.length }), {
      headers: { 'Content-Type': 'application/json' },
    });

  } catch (error) {
    console.error('An unexpected error occurred:', error);
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }
});

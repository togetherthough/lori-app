package com.example.lori

import io.flutter.embedding.android.FlutterActivity
import com.google.android.gms.maps.MapsInitializer
import android.os.Bundle

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        MapsInitializer.initialize(this)
    }
}

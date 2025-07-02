package com.example.android_app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.tooling.preview.Preview

/**
 * Minimal launcher activity to satisfy "Default Activity not found".
 * Replace or extend as needed. This simply shows a hello text.
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            HelloScreen()
        }
    }
}

@Composable
fun HelloScreen() {
    MaterialTheme {
        Text(text = "Hello from Lori app")
    }
}

@Preview(showBackground = true)
@Composable
fun HelloScreenPreview() {
    HelloScreen()
}

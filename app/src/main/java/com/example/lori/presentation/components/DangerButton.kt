package com.example.lori.presentation.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.runtime.getValue
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay

private const val PRESS_DURATION_MS: Long = 3_000L

/**
 * A circular button that emits [onDangerTriggered] after being pressed and held for
 * [PRESS_DURATION_MS] milliseconds.
 */
@Composable
fun DangerButton(modifier: Modifier = Modifier, onDangerTriggered: () -> Unit) {
    val isPressed: MutableState<Boolean> = remember { mutableStateOf(false) }
    val progress: MutableState<Float> = remember { mutableStateOf(0f) }

    val animatedProgress: Float by animateFloatAsState(targetValue = progress.value, label = "progress")

    LaunchedEffect(isPressed.value) {
        if (isPressed.value) {
            val step: Long = 50L // update every 50 ms
            var elapsed: Long = 0L
            while (elapsed < PRESS_DURATION_MS && isPressed.value) {
                delay(step)
                elapsed += step
                progress.value = elapsed.toFloat() / PRESS_DURATION_MS
            }
            if (elapsed >= PRESS_DURATION_MS && isPressed.value) {
                onDangerTriggered()
            }
            progress.value = 0f
        } else {
            progress.value = 0f
        }
    }

    Surface(
        modifier = modifier
            .size(72.dp)
            .pointerInput(Unit) {
                detectTapGestures(
                    onPress = {
                        isPressed.value = true
                        try {
                            awaitRelease()
                        } finally {
                            isPressed.value = false
                        }
                    }
                )
            },
        shape = MaterialTheme.shapes.large,
        color = if (isPressed.value) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary
    ) {
        Box(modifier = Modifier.background(Color.Transparent)) {
            Text(
                text = "SOS",
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                color = Color.White,
                modifier = Modifier
                    .matchParentSize()
            )
            // TODO: add circular progress indicator using [animatedProgress] if desired
        }
    }
}

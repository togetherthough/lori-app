package com.example.lori.presentation

import androidx.lifecycle.ViewModel
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow

class MainViewModel : ViewModel() {

    private val _dangerEvents: MutableSharedFlow<Unit> = MutableSharedFlow(replay = 0)
    val dangerEvents: SharedFlow<Unit> = _dangerEvents

    fun onDangerTriggered() {
        _dangerEvents.tryEmit(Unit)
    }
}

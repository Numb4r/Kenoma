package com.numb4r.kenoma

import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger

// A build dos amigos não recebe comandos por fora: a de verdade está em src/dono.
class DebugCommands {
    fun take(intent: Intent?) = Unit

    fun register(messenger: BinaryMessenger, opening: () -> Intent?) = Unit
}

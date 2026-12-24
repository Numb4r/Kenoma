package com.numb4r.kenoma

import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

// Comandos de debug do adb (0.24.2): `am start -n com.numb4r.kenoma/.MainActivity --es kenoma_cmd "..."`. O script do
// celular manda por aqui em vez de digitar; o Dart pega o que abriu o app e recebe os seguintes. Só na build do dono.
class DebugCommands {
    private var pending: String? = null
    private var channel: MethodChannel? = null

    fun take(intent: Intent?) {
        val cmd = intent?.getStringExtra("kenoma_cmd") ?: return
        intent.removeExtra("kenoma_cmd")
        val ch = channel
        if (ch != null) ch.invokeMethod("cmd", cmd) else pending = cmd
    }

    fun register(messenger: BinaryMessenger, opening: () -> Intent?) {
        val ch = MethodChannel(messenger, "kenoma/debug_cmd")
        ch.setMethodCallHandler { call, result ->
            if (call.method == "pending") {
                take(opening())
                result.success(pending)
                pending = null
            } else {
                result.notImplemented()
            }
        }
        channel = ch
    }
}

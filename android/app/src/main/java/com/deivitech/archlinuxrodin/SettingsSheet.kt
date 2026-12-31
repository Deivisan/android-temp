package com.deivitech.archlinuxrodin

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.os.Handler
import android.os.Looper
import kotlin.math.roundToInt

private val SheetBg = Color(0xFF111A25)
private val SheetText = Color(0xFFE7EEF7)
private val SheetDim = Color(0xFF8FA3BB)
private val SheetAccent = Color(0xFF45C8FF)
private val SheetLine = Color(0xFF2A4055)
private val SheetBad = Color(0xFFFF6B6B)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsSheet(settings: SettingsStore, onDismiss: () -> Unit) {
    val context = LocalContext.current
    var fontError by remember { mutableStateOf<String?>(null) }
    var orphanMsg by remember { mutableStateOf<String?>(null) }
    val picker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        if (settings.importFont(context, uri)) {
            fontError = null
        } else {
            fontError = "Não consegui carregar essa fonte. Use um arquivo .ttf ou .otf válido."
        }
    }

    ModalBottomSheet(onDismissRequest = onDismiss, containerColor = SheetBg, contentColor = SheetText) {
        Column(
            Modifier.fillMaxWidth().verticalScroll(rememberScrollState())
                .padding(start = 20.dp, end = 20.dp, bottom = 30.dp)
        ) {
            Text("Ajustes", color = SheetText, fontWeight = FontWeight.Bold, fontSize = 19.sp)
            Text("ArchLinux · Rodin", color = SheetDim, fontSize = 11.sp)
            Spacer(Modifier.height(16.dp))

            SectionLabel("Tema")
            Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                RODIN_THEMES.forEach { theme ->
                    ChoiceChip(theme.label, settings.themeId == theme.id) { settings.updateTheme(theme.id) }
                }
            }

            Spacer(Modifier.height(18.dp))
            SectionLabel("Fonte")
            Text("Tamanho: ${settings.fontSize} dp", color = SheetDim, fontSize = 12.sp)
            Slider(
                value = settings.fontSize.toFloat(),
                onValueChange = { settings.updateFontSize(it.roundToInt()) },
                valueRange = 8f..32f,
                steps = 23
            )
            Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ChoiceChip("Monospace", settings.fontMode == "mono") { settings.updateFontMode("mono") }
                ChoiceChip("Sans", settings.fontMode == "sans") { settings.updateFontMode("sans") }
                ChoiceChip("Serif", settings.fontMode == "serif") { settings.updateFontMode("serif") }
                if (settings.fontMode == "custom") {
                    ChoiceChip("Importada", true) {}
                }
            }
            Spacer(Modifier.height(8.dp))
            Text(
                if (settings.fontMode == "custom") "Fonte atual: ${settings.customFontName.ifBlank { "personalizada" }}"
                else "Toque em importar para usar um .ttf/.otf do aparelho.",
                color = SheetDim, fontSize = 11.5.sp, lineHeight = 17.sp
            )
            Spacer(Modifier.height(8.dp))
            Button(onClick = { picker.launch(arrayOf("font/*", "application/octet-stream", "*/*")) }) {
                Text("Importar fonte (.ttf/.otf)")
            }
            fontError?.let {
                Spacer(Modifier.height(6.dp))
                Text(it, color = SheetBad, fontSize = 11.5.sp)
            }

            Spacer(Modifier.height(18.dp))
            SectionLabel("Teclado")
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("Barra de teclas extras", color = SheetText, fontSize = 13.sp)
                    Text("ESC, CTRL, ALT, setas, TAB e atalhos", color = SheetDim, fontSize = 10.5.sp)
                }
                Switch(checked = settings.showExtraKeys, onCheckedChange = { settings.updateShowExtraKeys(it) })
            }

            Spacer(Modifier.height(18.dp))
            SectionLabel("Portal · sessões")
            Text(
                "O app é só um portal: as abas anexam a sessões tmux persistentes do chroot (rodin, rodin-2…), iniciadas pelo KernelSU no boot. Fechar ou forçar parada do app não derruba os processos; ao reabrir, ele reanexa. Sessões antigas com PTY morto podem ser encerradas aqui.",
                color = SheetDim, fontSize = 11.5.sp, lineHeight = 17.sp
            )
            Spacer(Modifier.height(8.dp))
            Button(onClick = {
                orphanMsg = "limpando…"
                Thread {
                    val msg = try {
                        val p = ProcessBuilder(
                            "/system/bin/su", "-c",
                            "sh /data/adb/modules/ArchLinux/bin/archctl orphans --kill"
                        ).redirectErrorStream(true).start()
                        val out = p.inputStream.bufferedReader().use { it.readText() }.trim()
                        p.waitFor()
                        out.ifBlank { "ok" }.takeLast(400)
                    } catch (t: Throwable) {
                        "erro: ${t.message ?: t.javaClass.simpleName}"
                    }
                    Handler(Looper.getMainLooper()).post { orphanMsg = msg }
                }.start()
            }) {
                Text("Limpar sessões órfãs")
            }
            orphanMsg?.let {
                Spacer(Modifier.height(6.dp))
                Text(it, color = SheetDim, fontSize = 11.sp, lineHeight = 16.sp)
            }

            Spacer(Modifier.height(18.dp))
            SectionLabel("Dicas")
            Text(
                "Toque no terminal para focar e digitar. Use ◫ para dividir ou fechar painel, + para nova aba, ⌨ para controlar o teclado e ⚙ para estes ajustes. As sessões usam root pelo KernelSU e entram no ArchLinux com o prompt Rodin >; desanexar sem matar: Ctrl-b d.",
                color = SheetDim, fontSize = 11.5.sp, lineHeight = 17.sp
            )
            Spacer(Modifier.height(14.dp))
            Text("ArchLinux 0.1 · portal Rodin", color = Color(0xFF5F7389), fontSize = 10.5.sp)
        }
    }
}

@Composable
private fun SectionLabel(text: String) {
    Text(text.uppercase(), color = Color(0xFF5F7389), fontSize = 10.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp)
    Spacer(Modifier.height(7.dp))
}

@Composable
private fun ChoiceChip(label: String, selected: Boolean, onClick: () -> Unit) {
    Box(
        Modifier.clip(RoundedCornerShape(999.dp))
            .background(if (selected) Color(0x331793D1) else Color(0xFF0B1219))
            .border(1.dp, if (selected) SheetAccent else SheetLine, RoundedCornerShape(999.dp))
            .clickable(onClick = onClick)
            .padding(horizontal = 13.dp, vertical = 7.dp)
    ) {
        Text(label, color = if (selected) SheetAccent else SheetText, fontSize = 11.5.sp, fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal)
    }
}

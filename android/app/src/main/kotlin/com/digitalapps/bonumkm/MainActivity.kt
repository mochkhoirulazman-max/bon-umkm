package com.digitalapps.bonumkm

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaDrm
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.security.MessageDigest
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val THERMAL_CHANNEL = "com.digitalapps.bonumkm/thermal_printer"
        private const val DEVICE_ID_CHANNEL = "com.digitalapps.bonumkm/device_identity"
        private const val REQUEST_BT_PERMISSIONS = 4102
        private val SPP_UUID: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
        private val WIDEVINE_UUID: UUID = UUID(-0x121074568629b532L, -0x5c37d8232ae2de13L)
    }

    private val printExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingStatusResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, THERMAL_CHANNEL)
            .setMethodCallHandler { call, result ->
                handleThermalCall(call, result)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_ID_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getStableHardwareId") {
                    result.success(computeStableHardwareId())
                } else {
                    result.notImplemented()
                }
            }
    }

    @SuppressLint("HardwareIds")
    private fun computeStableHardwareId(): String {
        var drm: MediaDrm? = null
        try {
            drm = MediaDrm(WIDEVINE_UUID)
            val rawId = drm.getPropertyByteArray(MediaDrm.PROPERTY_DEVICE_UNIQUE_ID)
            if (rawId.isNotEmpty()) {
                return sha256Hex(rawId)
            }
        } catch (_: Throwable) {
        } finally {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    drm?.close()
                } else {
                    @Suppress("DEPRECATION")
                    drm?.release()
                }
            } catch (_: Throwable) {
            }
        }

        val androidId = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ANDROID_ID
        ) ?: ""
        val fallbackRaw = "$androidId|${Build.BRAND}|${Build.MODEL}|${Build.BOARD}|${Build.HARDWARE}"
        return sha256Hex(fallbackRaw.toByteArray(Charsets.UTF_8))
    }

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        val sb = StringBuilder(digest.size * 2)
        for (b in digest) {
            sb.append(String.format("%02x", b))
        }
        return sb.toString()
    }

    private fun handleThermalCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermissionAndBluetooth" -> checkPermissionAndBluetooth(result)
            "getBondedDevices" -> getBondedDevices(result)
            "printRawBytes" -> {
                val macAddress = call.argument<String>("macAddress")
                val bytes = call.argument<ByteArray>("bytes")
                if (macAddress.isNullOrBlank() || bytes == null || bytes.isEmpty()) {
                    result.error("INVALID_ARGS", "Alamat MAC dan data struk wajib diisi.", null)
                    return
                }
                printRawBytes(macAddress, bytes, result)
            }
            "testPrint" -> {
                val macAddress = call.argument<String>("macAddress")
                if (macAddress.isNullOrBlank()) {
                    result.error("INVALID_ARGS", "Alamat MAC printer tidak boleh kosong.", null)
                    return
                }
                val bytes = call.argument<ByteArray>("bytes") ?: defaultTestBytes()
                printRawBytes(macAddress, bytes, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun getBluetoothAdapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    private fun hasBluetoothPermissions(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val connectGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.BLUETOOTH_CONNECT
            ) == PackageManager.PERMISSION_GRANTED
            val scanGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.BLUETOOTH_SCAN
            ) == PackageManager.PERMISSION_GRANTED
            connectGranted && scanGranted
        } else {
            true
        }
    }

    private fun buildStatusMap(permissionGranted: Boolean): Map<String, Boolean> {
        val adapter = getBluetoothAdapter()
        return mapOf(
            "supported" to (adapter != null),
            "permissionGranted" to permissionGranted,
            "bluetoothEnabled" to (adapter?.isEnabled == true)
        )
    }

    private fun checkPermissionAndBluetooth(result: MethodChannel.Result) {
        if (hasBluetoothPermissions()) {
            result.success(buildStatusMap(true))
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (pendingStatusResult != null) {
                result.success(buildStatusMap(false))
                return
            }
            pendingStatusResult = result
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.BLUETOOTH_CONNECT,
                    Manifest.permission.BLUETOOTH_SCAN
                ),
                REQUEST_BT_PERMISSIONS
            )
        } else {
            result.success(buildStatusMap(true))
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_BT_PERMISSIONS) {
            val pending = pendingStatusResult
            pendingStatusResult = null
            if (pending != null) {
                val granted = hasBluetoothPermissions()
                pending.success(buildStatusMap(granted))
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun getBondedDevices(result: MethodChannel.Result) {
        if (!hasBluetoothPermissions()) {
            result.error("PERMISSION_DENIED", "Izin Bluetooth belum diberikan.", null)
            return
        }
        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("BT_UNSUPPORTED", "Perangkat tidak mendukung Bluetooth.", null)
            return
        }
        if (!adapter.isEnabled) {
            result.error("BT_DISABLED", "Bluetooth belum aktif. Nyalakan Bluetooth terlebih dahulu.", null)
            return
        }
        val devices = adapter.bondedDevices
            ?.map { device ->
                mapOf(
                    "name" to (device.name ?: "Printer Bluetooth"),
                    "address" to device.address
                )
            }
            ?.sortedBy { it["name"] ?: "" }
            ?: emptyList()
        result.success(devices)
    }

    @SuppressLint("MissingPermission")
    private fun printRawBytes(
        macAddress: String,
        bytes: ByteArray,
        result: MethodChannel.Result
    ) {
        if (!hasBluetoothPermissions()) {
            result.error("PERMISSION_DENIED", "Izin Bluetooth belum diberikan.", null)
            return
        }
        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("BT_UNSUPPORTED", "Perangkat tidak mendukung Bluetooth.", null)
            return
        }
        if (!adapter.isEnabled) {
            result.error("BT_DISABLED", "Bluetooth belum aktif.", null)
            return
        }

        printExecutor.execute {
            var socket: BluetoothSocket? = null
            try {
                if (adapter.isDiscovering) {
                    adapter.cancelDiscovery()
                }
                val device = adapter.getRemoteDevice(macAddress)
                socket = device.createRfcommSocketToServiceRecord(SPP_UUID)
                socket.connect()
                val out = socket.outputStream
                out.write(bytes)
                out.flush()
                Thread.sleep(150)
                mainHandler.post { result.success(true) }
            } catch (e: IOException) {
                mainHandler.post {
                    result.error(
                        "PRINT_FAILED",
                        "Gagal terhubung ke printer ($macAddress): ${e.localizedMessage ?: "cek daya & jarak printer"}",
                        null
                    )
                }
            } catch (e: SecurityException) {
                mainHandler.post {
                    result.error("PERMISSION_DENIED", "Izin Bluetooth ditolak sistem.", null)
                }
            } catch (e: IllegalArgumentException) {
                mainHandler.post {
                    result.error("INVALID_MAC", "Alamat MAC printer tidak valid.", null)
                }
            } finally {
                try {
                    socket?.close()
                } catch (_: IOException) {
                }
            }
        }
    }

    private fun defaultTestBytes(): ByteArray {
        val text = "TES PRINTER BON UMKM\nKoneksi Bluetooth OK!\n\n\n"
        return byteArrayOf(0x1B, 0x40) + text.toByteArray(Charsets.US_ASCII)
    }

    override fun onDestroy() {
        printExecutor.shutdown()
        super.onDestroy()
    }
}

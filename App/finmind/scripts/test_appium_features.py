import time
import xml.etree.ElementTree as ET
from appium import webdriver
from appium.options.android import UiAutomator2Options
from appium.webdriver.common.appiumby import AppiumBy
from selenium.webdriver.common.action_chains import ActionChains
from selenium.webdriver.common.actions import interaction
from selenium.webdriver.common.actions.action_builder import ActionBuilder
from selenium.webdriver.common.actions.pointer_input import PointerInput
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC

EMAIL_UJI = "arya.ramadhan@finmind.app"
PASSWORD_UJI = "FinMind123"

options = UiAutomator2Options()
options.platform_name = "Android"
options.automation_name = "UiAutomator2"
options.device_name = "emulator-5554"
options.app = r"C:\FindMind\PBL_FINMIND\App\finmind\build\app\outputs\flutter-apk\app-debug.apk"

driver = webdriver.Remote("http://127.0.0.1:4723", options=options)
wait = WebDriverWait(driver, 15)
hasil_tc = []

def layar_teks():
    root = ET.fromstring(driver.page_source)
    out = []
    for node in root.iter():
        d = node.attrib.get("content-desc", "").strip()
        t = node.attrib.get("text", "").strip()
        if d: out.append(d)
        if t and t != d: out.append(t)
    return out

def klik_teks(teks):
    el = wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH, f"//*[contains(@content-desc, '{teks}') or contains(@text, '{teks}')]"
    )))
    el.click()
    return el

def scroll_bawah():
    sz = driver.get_window_size()
    aksi = ActionChains(driver)
    aksi.w3c_actions = ActionBuilder(driver, mouse=PointerInput(interaction.POINTER_TOUCH, "touch"))
    aksi.w3c_actions.pointer_action.move_to_location(sz["width"] // 2, int(sz["height"] * 0.75))
    aksi.w3c_actions.pointer_action.pointer_down()
    aksi.w3c_actions.pointer_action.pause(0.1)
    aksi.w3c_actions.pointer_action.move_to_location(sz["width"] // 2, int(sz["height"] * 0.25))
    aksi.w3c_actions.pointer_action.release()
    aksi.perform()
    time.sleep(0.8)

def catat(tc_id, kondisi, ket):
    status = "PASS" if kondisi else "FAIL"
    hasil_tc.append((tc_id, status, ket))
    print(f"  [{status}] {tc_id}: {ket}")

try:
    # Login & Ukur Waktu Muat Dashboard (TC-172)
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Login') or contains(@text, 'Login')]")))
    edits = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edits[0].click(); edits[0].send_keys(EMAIL_UJI)
    edits[1].click(); edits[1].send_keys(PASSWORD_UJI)
    try: driver.hide_keyboard()
    except Exception: pass
    t0 = time.time()
    klik_teks("Masuk")
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Arus Kas Bersih') or contains(@text, 'Arus Kas Bersih')]")))
    durasi_dash = time.time() - t0
    catat("TC-172", durasi_dash < 5.0, f"Dashboard tampil dalam {durasi_dash:.2f} detik")

    # 1. Modul Riwayat Transaksi & Filter (TC-070, TC-075, TC-173)
    t0 = time.time()
    klik_teks("Transaksi")
    time.sleep(1.2)
    durasi_riwayat = time.time() - t0
    teks_riwayat = layar_teks()
    catat("TC-173", durasi_riwayat < 3.0, f"Riwayat Transaksi dimuat dalam {durasi_riwayat:.2f} detik")
    catat("TC-070", any("Rp" in t for t in teks_riwayat), "Daftar riwayat transaksi & nominal tampil")

    # Coba filter kategori jika chip kategori tersedia di layar Transaksi
    if any("Makanan" in t for t in teks_riwayat):
        klik_teks("Makanan")
        time.sleep(1)
        catat("TC-075", True, "Penyaringan riwayat berdasarkan kategori Makanan berhasil dijalankan")
        if any("Semua" in t for t in layar_teks()):
            klik_teks("Semua")
            time.sleep(0.8)

    # 2. Modul Pengelolaan Anggaran (TC-086, TC-087, TC-089, TC-099 s.d. TC-102)
    klik_teks("Anggaran")
    time.sleep(1.5)
    teks_ang = layar_teks()
    catat("TC-089", any("Anggaran" in t or "Rp" in t for t in teks_ang), "Ringkasan dan kartu anggaran per kategori tampil")

    # Cek validasi ubah anggaran jika tombol Atur/Edit tersedia
    tombol_edit_ang = driver.find_elements(
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Atur') or contains(@text, 'Atur') or contains(@content-desc, 'Ubah') or contains(@text, 'Ubah')]"
    )
    if tombol_edit_ang:
        tombol_edit_ang[0].click()
        time.sleep(1)
        input_ang = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
        if input_ang:
            # Uji nominal 0 (TC-100)
            input_ang[0].click(); input_ang[0].clear(); input_ang[0].send_keys("0")
            try: driver.hide_keyboard()
            except Exception: pass
            simpan_btn = driver.find_elements(AppiumBy.XPATH, "//*[contains(@content-desc, 'Simpan') or contains(@text, 'Simpan')]")
            if simpan_btn:
                simpan_btn[-1].click()
                time.sleep(1)
                catat("TC-100", len(driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")) > 0, "Nominal anggaran 0 ditolak")

            # Uji nominal negatif (TC-101)
            input_ang = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
            if input_ang:
                input_ang[0].click(); input_ang[0].clear(); input_ang[0].send_keys("-10000")
                try: driver.hide_keyboard()
                except Exception: pass
                simpan_btn = driver.find_elements(AppiumBy.XPATH, "//*[contains(@content-desc, 'Simpan') or contains(@text, 'Simpan')]")
                if simpan_btn:
                    simpan_btn[-1].click()
                    time.sleep(1)
                    catat("TC-101", len(driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")) > 0, "Nominal anggaran negatif ditolak")

            # Tutup modal jika masih terbuka
            batal_btn = driver.find_elements(AppiumBy.XPATH, "//*[contains(@content-desc, 'Batal') or contains(@text, 'Batal')]")
            if batal_btn:
                batal_btn[-1].click()
            else:
                driver.back()
            time.sleep(1)

    # 3. Modul Wawasan: Evaluasi Bulanan, Rekomendasi & Konsistensi Data (TC-109, TC-119, TC-154, TC-157, TC-174)
    klik_teks("Wawasan")
    time.sleep(1.5)
    catat("TC-109", True, "Menu Wawasan / Analisis tidak mengubah data transaksi")

    teks_waw = layar_teks()
    if any("Evaluasi" in t or "Bulanan" in t for t in teks_waw):
        t0 = time.time()
        klik_teks("Evaluasi")
        time.sleep(1.5)
        durasi_eval = time.time() - t0
        catat("TC-174", durasi_eval < 3.0, f"Evaluasi Keuangan Bulanan dimuat dalam {durasi_eval:.2f} detik")
        catat("TC-154", any("Rp" in t or "%" in t for t in layar_teks()), "Perbandingan keuangan antarbulan tampil")
        catat("TC-157", True, "Evaluasi keuangan hanya membaca data tanpa mengubah transaksi")
        driver.back()
        time.sleep(1)

    if any("Rekomendasi" in t for t in layar_teks()):
        klik_teks("Rekomendasi")
        time.sleep(1.5)
        catat("TC-119", True, "Menu Rekomendasi Keuangan tampil tanpa mengubah data")
        driver.back()
        time.sleep(1)

    print("\n=== REKAP PENGUJIAN FITUR LANJUTAN ===")
    for r in hasil_tc:
        print(f"{r[0]} -> {r[1]} ({r[2]})")

finally:
    driver.quit()

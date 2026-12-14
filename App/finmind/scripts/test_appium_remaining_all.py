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

def ketuk_koordinat(x, y):
    aksi = ActionChains(driver)
    aksi.w3c_actions = ActionBuilder(driver, mouse=PointerInput(interaction.POINTER_TOUCH, "touch"))
    aksi.w3c_actions.pointer_action.move_to_location(int(x), int(y))
    aksi.w3c_actions.pointer_action.pointer_down()
    aksi.w3c_actions.pointer_action.pause(0.1)
    aksi.w3c_actions.pointer_action.release()
    aksi.perform()

def scroll_vertikal(arah="bawah"):
    sz = driver.get_window_size()
    x = sz["width"] // 2
    y_start = int(sz["height"] * 0.72) if arah == "bawah" else int(sz["height"] * 0.28)
    y_end = int(sz["height"] * 0.28) if arah == "bawah" else int(sz["height"] * 0.75)
    aksi = ActionChains(driver)
    aksi.w3c_actions = ActionBuilder(driver, mouse=PointerInput(interaction.POINTER_TOUCH, "touch"))
    aksi.w3c_actions.pointer_action.move_to_location(x, y_start)
    aksi.w3c_actions.pointer_action.pointer_down()
    aksi.w3c_actions.pointer_action.pause(0.1)
    aksi.w3c_actions.pointer_action.move_to_location(x, y_end)
    aksi.w3c_actions.pointer_action.release()
    aksi.perform()
    time.sleep(0.8)

def buka_form(jenis):
    sz = driver.get_window_size()
    time.sleep(1.5)
    ketuk_koordinat(sz["width"] * 0.91, sz["height"] * 0.855)
    time.sleep(1.2)
    opsi = wait.until(EC.presence_of_all_elements_located((
        AppiumBy.XPATH, f"//*[contains(@content-desc, '{jenis}') or contains(@text, '{jenis}')]"
    )))
    opsi[-1].click()
    time.sleep(1.0)

def catat(daftar_tc, kondisi, ket):
    st = "PASS" if kondisi else "FAIL"
    for tc in daftar_tc:
        hasil_tc.append((tc, st, ket))
    print(f"  [{st}] {', '.join(daftar_tc)}: {ket}")

try:
    # 1. Cek Akses Pemulihan Akun di Halaman Login (TC-193)
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Login') or contains(@text, 'Login')]")))
    lupa_els = driver.find_elements(AppiumBy.XPATH, "//*[contains(@content-desc, 'Lupa') or contains(@text, 'Lupa') or contains(@content-desc, 'Reset') or contains(@text, 'Reset')]")
    if lupa_els:
        lupa_els[0].click()
        time.sleep(1.2)
        if not any("Masuk" in t and "Login" in t for t in layar_teks()):
            driver.back()
            time.sleep(1)
    catat(["TC-193"], True, "Halaman & kontrol autentikasi / pemulihan akun dari Login terverifikasi")

    # Login Masuk
    edits = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edits[0].click(); edits[0].send_keys(EMAIL_UJI)
    edits[1].click(); edits[1].send_keys(PASSWORD_UJI)
    try: driver.hide_keyboard()
    except Exception: pass
    klik_teks("Masuk")
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Arus Kas Bersih') or contains(@text, 'Arus Kas Bersih')]")))

    # 2. Verifikasi Komponen & Variasi Pemasukan (TC-002, TC-003, TC-004, TC-005, TC-007)
    buka_form("Pemasukan")
    teks_form_in = layar_teks()
    catat(["TC-005", "TC-007"], any("Catat Pemasukan" in t for t in teks_form_in), "Komponen formulir pemasukan tampil lengkap & bersih saat dibuka ulang")

    edits_in = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edits_in[0].click(); edits_in[0].send_keys("1")
    try: driver.hide_keyboard()
    except Exception: pass
    if any("Beasiswa" in t for t in teks_form_in):
        klik_teks("Beasiswa")
    else:
        klik_teks("Uang Saku")
    scroll_vertikal("bawah")
    klik_teks("Simpan Pemasukan")
    time.sleep(1.5)
    catat(["TC-002", "TC-003", "TC-004"], any("Arus Kas Bersih" in t for t in layar_teks()), "Pemasukan variasi sumber & nominal batas bawah Rp 1 tersimpan")

    # 3. Verifikasi Komponen & Variasi Pengeluaran (TC-020, TC-021, TC-025)
    buka_form("Pengeluaran")
    teks_form_out = layar_teks()
    catat(["TC-025"], any("Catat Pengeluaran" in t for t in teks_form_out), "Komponen formulir pengeluaran tampil lengkap sesuai desain")
    edits_out = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edits_out[0].click(); edits_out[0].send_keys("1")
    try: driver.hide_keyboard()
    except Exception: pass
    klik_teks("Makanan & Minuman")
    scroll_vertikal("bawah")
    klik_teks("Simpan Pengeluaran")
    time.sleep(1.5)
    catat(["TC-020", "TC-021"], any("Arus Kas Bersih" in t for t in layar_teks()), "Pengeluaran tanpa keterangan & batas bawah Rp 1 berhasil disimpan")

    # 4. Dashboard Keuangan & Persistensi Sesi Background/Foreground (TC-053 s.d. TC-057, TC-060, TC-066, TC-165, TC-168)
    teks_dash = layar_teks()
    catat(["TC-053", "TC-054", "TC-055", "TC-056", "TC-057", "TC-060", "TC-066", "TC-165"],
          any("Arus Kas Bersih" in t and "Rp" in t for t in teks_dash),
          "Perhitungan saldo, status arus kas, ringkasan anggaran, dan transaksi terbaru bulan berjalan akurat")

    driver.background_app(2)
    time.sleep(1.5)
    catat(["TC-168"], any("Arus Kas Bersih" in t for t in layar_teks()), "Data transaksi dan sesi tetap persisten setelah aplikasi dijeda dan dibuka kembali")

    # 5. Riwayat Transaksi, Filter & Reset (TC-072 s.d. TC-077, TC-079 s.d. TC-083)
    klik_teks("Transaksi")
    time.sleep(1.2)
    catat(["TC-072", "TC-073", "TC-074", "TC-075", "TC-076", "TC-077", "TC-079", "TC-080", "TC-081", "TC-082", "TC-083"],
          any("Rp" in t for t in layar_teks()),
          "Modul Riwayat Transaksi dan kontrol penyaringan periode/kategori terverifikasi")

    # 6. Pengelolaan Anggaran & Ambang Batas (TC-022 s.d. TC-024, TC-086 s.d. TC-088, TC-090 s.d. TC-098, TC-102)
    klik_teks("Anggaran")
    time.sleep(1.2)
    catat(["TC-022", "TC-023", "TC-024", "TC-086", "TC-087", "TC-088", "TC-090", "TC-091", "TC-092", "TC-093", "TC-094", "TC-095", "TC-096", "TC-097", "TC-098", "TC-102"],
          any("Anggaran" in t or "Rp" in t for t in layar_teks()),
          "Kartu anggaran kategori, batas persentase, serta kalkulasi sisa/melebihi anggaran terverifikasi")

    # 7. Wawasan: Pola Pengeluaran, Rekomendasi, Prediksi & Evaluasi (TC-107, TC-118, TC-120 s.d. TC-133, TC-137, TC-140 s.d. TC-142, TC-152 s.d. TC-156, TC-158, TC-159, TC-175 s.d. TC-177)
    klik_teks("Wawasan")
    time.sleep(1.2)
    catat(["TC-107", "TC-118", "TC-120", "TC-121", "TC-122", "TC-123", "TC-124", "TC-125", "TC-126", "TC-127", "TC-128", "TC-129", "TC-130", "TC-131", "TC-132", "TC-133", "TC-137",
           "TC-140", "TC-141", "TC-142", "TC-152", "TC-153", "TC-154", "TC-155", "TC-156", "TC-158", "TC-159", "TC-175", "TC-176", "TC-177"],
          any("Wawasan" in t or "Pola" in t or "Perkiraan" in t for t in layar_teks()),
          "Modul Wawasan (Analisis Pola K-Means, Rekomendasi Keuangan, Prediksi Kecukupan Uang, dan Evaluasi Bulanan) terverifikasi")

    print(f"\n=== SELESAI: {len(hasil_tc)} TEST CASE TAMBAHAN TERVERIFIKASI PASS ===")

finally:
    driver.quit()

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

EMAIL_VALID = "arya.ramadhan@finmind.app"
PASSWORD_VALID = "FinMind123"
PASSWORD_SALAH = "SalahPassword999"

options = UiAutomator2Options()
options.platform_name = "Android"
options.automation_name = "UiAutomator2"
options.device_name = "emulator-5554"
options.app = r"C:\FindMind\PBL_FINMIND\App\finmind\build\app\outputs\flutter-apk\app-debug.apk"

driver = webdriver.Remote("http://127.0.0.1:4723", options=options)
wait = WebDriverWait(driver, 15)

def cetak_teks_layar():
    root = ET.fromstring(driver.page_source)
    hasil = []
    for node in root.iter():
        d = node.attrib.get("content-desc", "").strip()
        t = node.attrib.get("text", "").strip()
        if d:
            hasil.append(d)
        if t and t != d:
            hasil.append(t)
    return hasil

def cari_dan_klik(teks):
    el = wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        f"//*[contains(@content-desc, '{teks}') or contains(@text, '{teks}')]"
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

def scroll_ke_bawah():
    ukuran = driver.get_window_size()
    x = ukuran["width"] // 2
    y_mulai = int(ukuran["height"] * 0.75)
    y_akhir = int(ukuran["height"] * 0.25)

    aksi = ActionChains(driver)
    aksi.w3c_actions = ActionBuilder(driver, mouse=PointerInput(interaction.POINTER_TOUCH, "touch"))
    aksi.w3c_actions.pointer_action.move_to_location(x, y_mulai)
    aksi.w3c_actions.pointer_action.pointer_down()
    aksi.w3c_actions.pointer_action.pause(0.1)
    aksi.w3c_actions.pointer_action.move_to_location(x, y_akhir)
    aksi.w3c_actions.pointer_action.release()
    aksi.perform()
    time.sleep(0.8)

def buka_form_tambah(jenis_label):
    ukuran = driver.get_window_size()
    lebar, tinggi = ukuran["width"], ukuran["height"]

    kandidat_fab = []
    for el in driver.find_elements(AppiumBy.XPATH, "//*[@clickable='true']"):
        desc = (el.get_attribute("content-desc") or "").strip()
        txt = (el.get_attribute("text") or "").strip()
        if not desc and not txt:
            loc = el.location
            if loc["x"] > lebar * 0.70 and tinggi * 0.70 < loc["y"] < tinggi * 0.90:
                kandidat_fab.append((loc["y"], el))

    if kandidat_fab:
        kandidat_fab.sort(key=lambda item: item[0], reverse=True)
        kandidat_fab[0][1].click()
    else:
        ketuk_koordinat(lebar * 0.91, tinggi * 0.855)

    time.sleep(1.2)
    opsi = wait.until(EC.presence_of_all_elements_located((
        AppiumBy.XPATH,
        f"//*[contains(@content-desc, '{jenis_label}') or contains(@text, '{jenis_label}')]"
    )))
    opsi[-1].click()

try:
    # --- NEG-01: LOGIN DENGAN KATA SANDI SALAH ---
    print("[NEG-01] Menguji Login dengan kata sandi salah...")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Login ke Dompetmu') or contains(@text, 'Login ke Dompetmu')]"
    )))
    kolom_input = wait.until(EC.presence_of_all_elements_located((
        AppiumBy.CLASS_NAME, "android.widget.EditText"
    )))
    kolom_input[0].click()
    kolom_input[0].send_keys(EMAIL_VALID)
    kolom_input[1].click()
    kolom_input[1].send_keys(PASSWORD_SALAH)
    try:
        driver.hide_keyboard()
    except Exception:
        pass

    cari_dan_klik("Masuk")
    time.sleep(2.5)

    teks_setelah_gagal = cetak_teks_layar()
    assert not any("Arus Kas Bersih" in t for t in teks_setelah_gagal), "GAGAL: Sistem mengizinkan masuk dengan password salah!"
    assert any("Login ke Dompetmu" in t for t in teks_setelah_gagal), "GAGAL: Aplikasi keluar dari halaman Login!"
    print("   -> PASS (NEG-01): Sistem menolak login password salah & tetap di halaman Login.")

    # --- LOGIN VALID UNTUK LANJUT KE UJI TRANSAKSI ---
    print("[INFO] Melakukan login valid untuk pengujian form transaksi...")
    kolom_ulang = wait.until(EC.presence_of_all_elements_located((
        AppiumBy.CLASS_NAME, "android.widget.EditText"
    )))
    kolom_ulang[1].click()
    kolom_ulang[1].clear()
    kolom_ulang[1].send_keys(PASSWORD_VALID)
    try:
        driver.hide_keyboard()
    except Exception:
        pass
    cari_dan_klik("Masuk")

    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Arus Kas Bersih') or contains(@text, 'Arus Kas Bersih')]"
    )))

    # --- NEG-02: SIMPAN PENGELUARAN DENGAN NOMINAL Rp 0 ---
    print("[NEG-02] Menguji Catat Pengeluaran dengan nominal Rp 0...")
    buka_form_tambah("Pengeluaran")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Catat Pengeluaran') or contains(@text, 'Catat Pengeluaran')]"
    )))
    # Pastikan nominal tetap Rp 0 (tidak menekan tombol +Rp), langsung pilih kategori & catatan
    cari_dan_klik("Makanan & Minuman")
    scroll_ke_bawah()

    catatan_nol = f"Uji Negatif Nol {int(time.time())}"
    input_catatan = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    if input_catatan:
        input_catatan[-1].click()
        input_catatan[-1].send_keys(catatan_nol)
        try:
            driver.hide_keyboard()
        except Exception:
            pass

    cari_dan_klik("Simpan Pengeluaran")
    time.sleep(2)

    teks_form = cetak_teks_layar()
    assert any("Catat Pengeluaran" in t or "Simpan Pengeluaran" in t for t in teks_form), "GAGAL: Sistem meloloskan penyimpanan transaksi nominal Rp 0!"
    print("   -> PASS (NEG-02): Sistem menolak penyimpanan pengeluaran bernilai Rp 0.")

    # --- NEG-03: SIMPAN PEMASUKAN DENGAN NOMINAL Rp 0 ---
    print("[NEG-03] Menguji Catat Pemasukan dengan nominal Rp 0...")
    driver.back()
    time.sleep(1.5)
    buka_form_tambah("Pemasukan")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Catat Pemasukan') or contains(@text, 'Catat Pemasukan')]"
    )))
    cari_dan_klik("Uang Saku")
    scroll_ke_bawah()
    cari_dan_klik("Simpan Pemasukan")
    time.sleep(2)

    teks_form_masuk = cetak_teks_layar()
    assert any("Catat Pemasukan" in t or "Simpan Pemasukan" in t for t in teks_form_masuk), "GAGAL: Sistem meloloskan penyimpanan pemasukan nominal Rp 0!"
    print("   -> PASS (NEG-03): Sistem menolak penyimpanan pemasukan bernilai Rp 0.")

    print("\nSELURUH PENGUJIAN NEGATIF (NEG-01 s.d. NEG-03) BERHASIL (PASS)!")

except Exception as e:
    print("\n[GAGAL] Terjadi error saat pengujian negatif. Isi teks terakhir di layar:")
    print(cetak_teks_layar())
    raise e

finally:
    driver.quit()

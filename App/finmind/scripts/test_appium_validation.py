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

def buka_form_dari_beranda(jenis):
    for _ in range(3):
        if any("Arus Kas Bersih" in t for t in layar_teks()):
            break
        sz = driver.get_window_size()
        ketuk_koordinat(sz["width"] * 0.08, sz["height"] * 0.065)
        time.sleep(1.2)

    time.sleep(2.2)
    sz = driver.get_window_size()
    w, h = sz["width"], sz["height"]

    for _ in range(3):
        ketuk_koordinat(w * 0.91, h * 0.855)
        time.sleep(1.2)
        opsi = driver.find_elements(
            AppiumBy.XPATH, f"//*[contains(@content-desc, '{jenis}') or contains(@text, '{jenis}')]"
        )
        if opsi:
            opsi[-1].click()
            break

    judul_form = f"Catat {jenis}"
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH, f"//*[contains(@content-desc, '{judul_form}') or contains(@text, '{judul_form}')]"
    )))
    time.sleep(0.6)

def isi_nominal_bersih(teks_nominal):
    scroll_vertikal("atas")
    edits = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edit = edits[0]
    edit.click()
    time.sleep(0.3)
    # Pindahkan kursor ke ujung kanan dan hapus semua karakter satu per satu via ADB
    driver.press_keycode(123)  # KEYCODE_MOVE_END
    for _ in range(15):
        driver.press_keycode(67)  # KEYCODE_DEL (Backspace)
    if teks_nominal:
        edit.send_keys(teks_nominal)
    try:
        driver.hide_keyboard()
    except Exception:
        pass
    time.sleep(0.4)

def catat(tc_id, kondisi, ket):
    status = "PASS" if kondisi else "FAIL"
    hasil_tc.append((tc_id, status, ket))
    print(f"  [{status}] {tc_id}: {ket}")

try:
    # 1. Login Valid
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Login') or contains(@text, 'Login')]")))
    edits = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edits[0].click(); edits[0].send_keys(EMAIL_UJI)
    edits[1].click(); edits[1].send_keys(PASSWORD_UJI)
    try: driver.hide_keyboard()
    except Exception: pass
    klik_teks("Masuk")
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Arus Kas Bersih') or contains(@text, 'Arus Kas Bersih')]")))

    # 2. Validasi Pemasukan
    buka_form_dari_beranda("Pemasukan")

    # TC-011: Semua kosong
    scroll_vertikal("bawah")
    klik_teks("Simpan Pemasukan")
    time.sleep(0.8)
    catat("TC-011", any("Catat Pemasukan" in t or "Simpan Pemasukan" in t for t in layar_teks()), "Seluruh isian wajib pemasukan kosong ditolak")

    # TC-008: Sumber dipilih, nominal tetap kosong
    scroll_vertikal("atas")
    klik_teks("Uang Saku")
    scroll_vertikal("bawah")
    klik_teks("Simpan Pemasukan")
    time.sleep(0.8)
    catat("TC-008", any("Catat Pemasukan" in t or "Simpan Pemasukan" in t for t in layar_teks()), "Nominal pemasukan dikosongkan ditolak")

    # TC-014, TC-015, TC-016: Nominal negatif, huruf, campuran (dengan Sumber sudah terpilih)
    for tc_id, val_uji, label in [("TC-014", "-50000", "Nominal pemasukan negatif"), ("TC-015", "abc", "Nominal pemasukan huruf"), ("TC-016", "50rb", "Nominal pemasukan campuran")]:
        isi_nominal_bersih(val_uji)
        scroll_vertikal("bawah")
        klik_teks("Simpan Pemasukan")
        time.sleep(0.8)
        catat(tc_id, any("Catat Pemasukan" in t or "Simpan Pemasukan" in t for t in layar_teks()), f"{label} ({val_uji}) ditolak")

    # TC-006: Batal / Kembali tanpa menyimpan
    sz = driver.get_window_size()
    ketuk_koordinat(sz["width"] * 0.08, sz["height"] * 0.065)
    time.sleep(1.5)
    catat("TC-006", any("Arus Kas Bersih" in t for t in layar_teks()), "Pembatalan form pemasukan kembali ke Beranda tanpa simpan")

    # TC-010: Nominal terisi, Sumber belum dipilih (buka form baru yang sumbernya masih kosong)
    buka_form_dari_beranda("Pemasukan")
    isi_nominal_bersih("100000")
    scroll_vertikal("bawah")
    klik_teks("Simpan Pemasukan")
    time.sleep(0.8)
    catat("TC-010", any("Catat Pemasukan" in t or "Simpan Pemasukan" in t for t in layar_teks()), "Sumber pemasukan belum dipilih ditolak")

    ketuk_koordinat(sz["width"] * 0.08, sz["height"] * 0.065)
    time.sleep(1.5)

    # 3. Validasi Pengeluaran
    buka_form_dari_beranda("Pengeluaran")

    # TC-031: Semua kosong
    scroll_vertikal("bawah")
    klik_teks("Simpan Pengeluaran")
    time.sleep(0.8)
    catat("TC-031", any("Catat Pengeluaran" in t or "Simpan Pengeluaran" in t for t in layar_teks()), "Seluruh isian wajib pengeluaran kosong ditolak")

    # TC-028: Kategori dipilih, nominal tetap kosong
    scroll_vertikal("atas")
    klik_teks("Makanan & Minuman")
    scroll_vertikal("bawah")
    klik_teks("Simpan Pengeluaran")
    time.sleep(0.8)
    catat("TC-028", any("Catat Pengeluaran" in t or "Simpan Pengeluaran" in t for t in layar_teks()), "Nominal pengeluaran dikosongkan ditolak")

    # TC-034 & TC-035: Nominal negatif & huruf (dengan Kategori sudah terpilih)
    for tc_id, val_uji, label in [("TC-034", "-25000", "Nominal pengeluaran negatif"), ("TC-035", "abc", "Nominal pengeluaran huruf")]:
        isi_nominal_bersih(val_uji)
        scroll_vertikal("bawah")
        klik_teks("Simpan Pengeluaran")
        time.sleep(0.8)
        catat(tc_id, any("Catat Pengeluaran" in t or "Simpan Pengeluaran" in t for t in layar_teks()), f"{label} ({val_uji}) ditolak")

    # TC-027: Batal pengeluaran
    ketuk_koordinat(sz["width"] * 0.08, sz["height"] * 0.065)
    time.sleep(1.5)
    catat("TC-027", any("Arus Kas Bersih" in t for t in layar_teks()), "Pembatalan form pengeluaran kembali ke Beranda tanpa simpan")

    # TC-030: Nominal terisi, Kategori belum dipilih
    buka_form_dari_beranda("Pengeluaran")
    klik_teks("+Rp 20.000")
    scroll_vertikal("bawah")
    klik_teks("Simpan Pengeluaran")
    time.sleep(0.8)
    catat("TC-030", any("Catat Pengeluaran" in t or "Simpan Pengeluaran" in t for t in layar_teks()), "Kategori pengeluaran belum dipilih ditolak")

    ketuk_koordinat(sz["width"] * 0.08, sz["height"] * 0.065)
    time.sleep(1.5)

    # 4. Logout & Uji Validasi Email Login (TC-192)
    klik_teks("Profil")
    time.sleep(1)
    scroll_vertikal("bawah")
    klik_teks("Keluar")
    time.sleep(1)
    konf = driver.find_elements(AppiumBy.XPATH, "//*[@content-desc='Keluar' or @text='Keluar' or @content-desc='Ya' or @text='Ya']")
    if konf:
        konf[-1].click()
    wait.until(EC.presence_of_element_located((AppiumBy.XPATH, "//*[contains(@content-desc, 'Login') or contains(@text, 'Login')]")))

    edits = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    edits[0].click(); edits[0].send_keys("emailtanpaat.com")
    edits[1].click(); edits[1].send_keys("FinMind123")
    try: driver.hide_keyboard()
    except Exception: pass
    klik_teks("Masuk")
    time.sleep(1.5)
    catat("TC-192", any("Login" in t or "Masuk" in t for t in layar_teks()), "Login format email tidak valid ditolak")

    print("\n=== REKAP VALIDASI FORM & AUTH ===")
    for r in hasil_tc:
        print(f"{r[0]} -> {r[1]} ({r[2]})")

finally:
    driver.quit()

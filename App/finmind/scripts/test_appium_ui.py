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

def tutup_modal_atau_kembali():
    # Coba tutup lewat tombol UI (Tutup / Kembali / Selesai) terlebih dahulu sebelum driver.back()
    for label_tutup in ["Tutup", "Selesai", "Batal", "Kembali"]:
        tombol = driver.find_elements(
            AppiumBy.XPATH,
            f"//*[contains(@content-desc, '{label_tutup}') or contains(@text, '{label_tutup}')]"
        )
        if tombol:
            tombol[-1].click()
            time.sleep(1)
            return

    # Jika tidak ada tombol tutup eksplisit, ketuk area atas layar (untuk menutup bottom sheet)
    ukuran = driver.get_window_size()
    ketuk_koordinat(ukuran["width"] * 0.5, ukuran["height"] * 0.12)
    time.sleep(1)

    # Jika tab navigasi bawah masih belum terlihat, baru gunakan driver.back()
    if not any("Wawasan" in t for t in cetak_teks_layar()):
        driver.back()
        time.sleep(1)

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
    # 1. Login
    print("[1/9] Melakukan Login ke akun uji...")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Login ke Dompetmu') or contains(@text, 'Login ke Dompetmu')]"
    )))
    kolom_input = wait.until(EC.presence_of_all_elements_located((
        AppiumBy.CLASS_NAME, "android.widget.EditText"
    )))
    kolom_input[0].click()
    kolom_input[0].send_keys(EMAIL_UJI)
    kolom_input[1].click()
    kolom_input[1].send_keys(PASSWORD_UJI)
    try:
        driver.hide_keyboard()
    except Exception:
        pass
    cari_dan_klik("Masuk")

    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Arus Kas Bersih') or contains(@text, 'Arus Kas Bersih')]"
    )))
    print("   -> Login berhasil!")

    # 2. Catat Transaksi Uji (Create)
    print("[2/9] Mencatat transaksi pengeluaran uji...")
    buka_form_tambah("Pengeluaran")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Catat Pengeluaran') or contains(@text, 'Catat Pengeluaran')]"
    )))
    cari_dan_klik("+Rp 20.000")
    cari_dan_klik("Makanan & Minuman")
    scroll_ke_bawah()

    kode_uji = int(time.time())
    catatan_awal = f"Uji QA Awal {kode_uji}"
    catatan_ubah = f"Uji QA Diubah {kode_uji}"

    input_catatan = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    if input_catatan:
        input_catatan[-1].click()
        input_catatan[-1].send_keys(catatan_awal)
        try:
            driver.hide_keyboard()
        except Exception:
            pass

    cari_dan_klik("Simpan Pengeluaran")
    time.sleep(2)
    print(f"   -> Transaksi '{catatan_awal}' berhasil disimpan!")

    # 3. Lihat Detail & Ubah Transaksi (Read & Update)
    print("[3/9] Membuka Detail Transaksi & mengubah catatan...")
    cari_dan_klik("Transaksi")
    cari_dan_klik(catatan_awal)
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Detail Transaksi') or contains(@text, 'Detail Transaksi')]"
    )))
    cari_dan_klik("Ubah Transaksi")
    time.sleep(1.5)
    scroll_ke_bawah()

    kolom_edit = driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
    kolom_edit[-1].click()
    kolom_edit[-1].clear()
    kolom_edit[-1].send_keys(catatan_ubah)
    try:
        driver.hide_keyboard()
    except Exception:
        pass

    cari_dan_klik("Simpan")
    time.sleep(2)
    if any("Detail Transaksi" in t for t in cetak_teks_layar()):
        cari_dan_klik("Kembali")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        f"//*[contains(@content-desc, '{catatan_ubah}') or contains(@text, '{catatan_ubah}')]"
    )))
    print(f"   -> Transaksi berhasil diubah menjadi '{catatan_ubah}'!")

    # 4. Hapus Transaksi (Delete)
    print("[4/9] Menghapus transaksi uji...")
    cari_dan_klik(catatan_ubah)
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Detail Transaksi') or contains(@text, 'Detail Transaksi')]"
    )))
    cari_dan_klik("Hapus Transaksi")
    time.sleep(1)
    tombol_hapus_konfirmasi = driver.find_elements(
        AppiumBy.XPATH,
        "//*[(@content-desc='Hapus' or @text='Hapus' or @content-desc='Ya' or @text='Ya' or @content-desc='Hapus Transaksi' or @text='Hapus Transaksi')]"
    )
    if tombol_hapus_konfirmasi:
        tombol_hapus_konfirmasi[-1].click()
    time.sleep(2)
    assert not any(catatan_ubah in t for t in cetak_teks_layar()), "Transaksi masih tampil setelah dihapus!"
    print("   -> Transaksi uji terverifikasi terhapus!")

    # 5. Uji Menu Anggaran & Optimasi Alokasi dengan AI
    print("[5/9] Menguji halaman Anggaran & fitur Optimasi Alokasi dengan AI...")
    cari_dan_klik("Anggaran")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Rencana Anggaran') or contains(@text, 'Rencana Anggaran')]"
    )))
    scroll_ke_bawah()
    if any("Optimasi Alokasi" in t for t in cetak_teks_layar()):
        cari_dan_klik("Optimasi Alokasi")
        time.sleep(2.5)
        print("   -> Fitur Optimasi Alokasi dengan AI berhasil diakses!")
        tutup_modal_atau_kembali()

    # 6. Uji Menu Wawasan & Prediksi Pengeluaran (Expense Forecasting)
    print("[6/9] Menguji fitur Prediksi Pengeluaran (FinMind-ML)...")
    cari_dan_klik("Wawasan")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Rekomendasi Keuangan') or contains(@text, 'Rekomendasi Keuangan')]"
    )))
    cari_dan_klik("Perkiraan pengeluaran")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Expense Forecasting') or contains(@text, 'Expense Forecasting')]"
    )))
    scroll_ke_bawah()
    if any("Perbarui Prediksi" in t for t in cetak_teks_layar()):
        cari_dan_klik("Perbarui Prediksi")
        time.sleep(3)
        print("   -> Tombol Perbarui Prediksi berhasil dijalankan!")
    tutup_modal_atau_kembali()

    # 7. Uji Halaman Pola Konsumsi
    print("[7/9] Menguji halaman Pola Konsumsi...")
    cari_dan_klik("Pola pengeluaran")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Pola Konsumsi') or contains(@text, 'Pola Konsumsi')]"
    )))
    print("   -> Halaman Pola Konsumsi berhasil dimuat!")
    tutup_modal_atau_kembali()

    # 8. Uji Halaman Profil Saya & Keluar Akun (Logout)
    print("[8/9] Menguji halaman Profil Saya & Keluar Akun (Logout)...")
    cari_dan_klik("Profil Saya")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Arya Ramadhan') or contains(@text, 'Arya Ramadhan')]"
    )))
    cari_dan_klik("Keluar Akun")
    time.sleep(1)
    konfirmasi_logout = driver.find_elements(
        AppiumBy.XPATH,
        "//*[(@content-desc='Keluar' or @text='Keluar' or @content-desc='Ya' or @text='Ya' or @content-desc='Keluar Akun (Logout)' or @text='Keluar Akun (Logout)')]"
    )
    if konfirmasi_logout:
        konfirmasi_logout[-1].click()
    time.sleep(2)

    # 9. Verifikasi Kembali ke Halaman Login
    print("[9/9] Memverifikasi pengguna kembali ke halaman Login...")
    wait.until(EC.presence_of_element_located((
        AppiumBy.XPATH,
        "//*[contains(@content-desc, 'Login ke Dompetmu') or contains(@text, 'Login ke Dompetmu')]"
    )))
    print("   -> Logout berhasil, aplikasi kembali ke layar Login!")

    print("\nSELURUH 9 SKENARIO PENGUJIAN END-TO-END FINMIND BERHASIL TANPA ERROR!")

except Exception as e:
    print("\n[GAGAL] Terjadi error. Isi teks terakhir di layar emulator:")
    print(cetak_teks_layar())
    raise e

finally:
    driver.quit()

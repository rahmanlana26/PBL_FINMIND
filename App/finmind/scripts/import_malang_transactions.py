"""Import explicitly estimated living expenses into the configured FinMind database.

Preview: python scripts/import_malang_transactions.py
Inspect account: add --email EMAIL --inspect
Persist: add --email EMAIL --apply (never creates an account or deletes history).
Dependencies can be placed in build/finmind-data-tools. No secrets are printed.
"""

import argparse
from collections import Counter, defaultdict
from datetime import date, timedelta
from decimal import Decimal
import json
from pathlib import Path
import sys
from time import time_ns

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "build" / "finmind-data-tools"))
BACKEND = ROOT.parents[2] / "backend" / "finmind-BE"
sys.path.insert(0, str(BACKEND))
START = date(2026, 11, 1)
END = date(2026, 12, 11)
MARKER = "[FM-MALANG-2026]"


def build_rows():
    rows = []

    def add(day, category, amount, description, kind="pengeluaran"):
        rows.append(dict(tanggal=day.isoformat(), kategori=category,
                         nominal=amount, jenis=kind,
                         catatan=f"{MARKER} Estimasi: {description}"))

    day = START
    meals = [("Nasi telur sayur", 12000), ("Nasi ayam", 15000),
             ("Nasi pecel", 12000), ("Nasi lauk tempe telur", 13000),
             ("Nasi soto ayam", 14000), ("Nasi lalapan", 15000)]
    while day <= END:
        offset = (day - START).days
        if day.day == 1:
            add(day, "Uang Saku / Kiriman", 2000000,
                "Kiriman orang tua untuk " + day.strftime("%Y-%m"), "pemasukan")
            add(day, "Kos & Utilitas", 500000, "Sewa kos " + day.strftime("%Y-%m"))
        # Friday: one purchased meal. Tuesday/Saturday: three. Others: two.
        count = 1 if day.weekday() == 4 else (3 if day.weekday() in (1, 5) else 2)
        slots = ["siang"] if count == 1 else (["siang", "malam"] if count == 2
                                                else ["pagi", "siang", "malam"])
        for index, slot in enumerate(slots):
            menu, amount = meals[(offset + index * 2) % len(meals)]
            add(day, "Makanan & Minuman", amount, f"Makan {slot}, {menu}, Malang")
        day += timedelta(days=1)

    coffee = [(11, 4, 7000), (11, 8, 12000), (11, 12, 10000),
              (11, 16, 15000), (11, 20, 20000), (11, 24, 7000),
              (11, 29, 25000), (12, 3, 12000), (12, 6, 18000), (12, 10, 10000)]
    for month, number, amount in coffee:
        add(date(2026, month, number), "Hiburan & Gaya Hidup", amount,
            "Ngopi di Malang, satu kunjungan")
    for day in (date(2026, 11, 1), date(2026, 11, 23)):
        add(day, "Transportasi", 10000,
            "Bensin 1 liter; asumsi Rp10.000/liter, 45 km/liter, perjalanan 2 km/hari")
    for month, number, amount, note in [(11, 5, 10000, "Fotokopi materi kuliah"),
                                       (11, 18, 20000, "Cetak laporan tugas"),
                                       (12, 4, 10000, "Fotokopi materi kuliah"),
                                       (12, 9, 10000, "Cetak laporan tugas")]:
        add(date(2026, month, number), "Akademik & Buku", amount, note)
    rows.sort(key=lambda row: row["tanggal"])
    validate(rows)
    return rows


def validate(rows):
    meals = Counter()
    for row in rows:
        day = date.fromisoformat(row["tanggal"])
        assert START <= day <= END and row["nominal"] > 0
        assert len(row["catatan"]) <= 255
        if "Estimasi: Makan " in row["catatan"]:
            assert 12000 <= row["nominal"] <= 15000
            meals[day] += 1
    for offset in range((END - START).days + 1):
        day = START + timedelta(days=offset)
        assert meals[day] == 1 if day.weekday() == 4 else 2 <= meals[day] <= 3
    income = [row for row in rows if row["jenis"] == "pemasukan"]
    assert [(r["tanggal"], r["nominal"]) for r in income] == [
        ("2026-11-01", 2000000), ("2026-12-01", 2000000)]
    coffee = [row for row in rows if "Ngopi di Malang" in row["catatan"]]
    assert len(coffee) <= 10 and all(7000 <= r["nominal"] <= 25000 for r in coffee)
    assert sum(r["nominal"] for r in rows if r["kategori"] == "Akademik & Buku") <= 50000
    balance = 0
    for row in rows:
        balance += row["nominal"] * (1 if row["jenis"] == "pemasukan" else -1)
        assert balance >= 0, "Schedule spends unavailable money"


def summary(rows):
    months = defaultdict(lambda: {"pemasukan": 0, "pengeluaran": 0, "categories": defaultdict(int)})
    for row in rows:
        month = months[row["tanggal"][:7]]
        month[row["jenis"]] += row["nominal"]
        if row["jenis"] == "pengeluaran":
            month["categories"][row["kategori"]] += row["nominal"]
    for month in months.values():
        month["saldo_periode"] = month["pemasukan"] - month["pengeluaran"]
    return dict(months)


def database_action(args, rows):
    from sqlalchemy import func, select
    from sqlalchemy.orm import Session
    from app.database import engine
    from app.models import Category, Transaction, User

    with engine.connect() as connection, connection.begin():
        with Session(bind=connection, join_transaction_mode="create_savepoint") as db:
            user = db.scalar(select(User).where(func.lower(User.email) == args.email.lower()).with_for_update())
            if user is None or user.role != "mahasiswa":
                raise ValueError("Akun mahasiswa tidak ditemukan; tidak ada perubahan.")
            existing = list(db.scalars(select(Transaction).where(
                Transaction.user_id == user.id, Transaction.tanggal >= START,
                Transaction.tanggal <= END)))
            print(json.dumps({"email": user.email, "existing_transactions": len(existing),
                              "estimated_transactions": sum((r.catatan or "").startswith(MARKER) for r in existing)}))
            if args.inspect:
                return
            if any(not (r.catatan or "").startswith(MARKER) for r in existing):
                raise ValueError("Ada transaksi lain pada periode ini. Impor dihentikan agar tidak menggandakan pemasukan/pengeluaran.")
            expected = {(r["tanggal"], r["catatan"]): r for r in rows}
            found = set()
            for row in existing:
                key = (row.tanggal.isoformat(), row.catatan)
                spec = expected.get(key)
                if key in found or spec is None or row.nominal != Decimal(spec["nominal"]) or row.kategori != spec["kategori"] or row.jenis != spec["jenis"]:
                    raise ValueError("Data estimasi telah berubah/terduplikasi; tidak akan ditimpa.")
                found.add(key)
            # Store a pre-import audit without passwords or database credentials.
            audit = ROOT / "build" / "malang-import"
            audit.mkdir(parents=True, exist_ok=True)
            (audit / f"before-user-{user.id}-{time_ns()}.json").write_text(json.dumps([
                dict(id=r.id, tanggal=str(r.tanggal), nominal=str(r.nominal),
                     kategori=r.kategori, jenis=r.jenis, catatan=r.catatan)
                for r in existing], indent=2), encoding="utf-8")
            categories = list(db.scalars(select(Category).where(
                (Category.user_id == user.id) | Category.user_id.is_(None))))
            created = 0
            for spec in rows:
                if (spec["tanggal"], spec["catatan"]) in found:
                    continue
                category = next((c for c in categories if c.nama == spec["kategori"] and c.jenis == spec["jenis"]), None)
                if category is None:
                    category = Category(nama=spec["kategori"], jenis=spec["jenis"], user_id=user.id)
                    db.add(category)
                    db.flush()
                    categories.append(category)
                db.add(Transaction(user_id=user.id, category_id=category.id,
                                   **{**spec, "tanggal": date.fromisoformat(spec["tanggal"])}))
                created += 1
            db.flush()
            if created:
                from app.services.finance_sync import sync_budget_and_prediction
                for month in sorted(summary(rows)):
                    sync_budget_and_prediction(db, user.id, month, include_prediction=False)
            db.commit()
            actual = list(db.scalars(select(Transaction).where(
                Transaction.user_id == user.id, Transaction.tanggal >= START, Transaction.tanggal <= END)))
            assert len(actual) == len(rows)
            actual_rows = [dict(tanggal=str(r.tanggal), kategori=r.kategori,
                                nominal=int(r.nominal), jenis=r.jenis) for r in actual]
            assert summary(actual_rows) == summary(rows)
            print(json.dumps({"inserted": created, "verified_in_database": len(actual),
                              "summary": summary(actual_rows)}, ensure_ascii=False, indent=2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--email")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--inspect", action="store_true")
    action.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    rows = build_rows()
    output = ROOT / "build" / "malang-import"
    output.mkdir(parents=True, exist_ok=True)
    (output / "estimated-transactions.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({"source": "Estimasi berdasarkan batas anggaran pengguna, bukan bukti transaksi aktual",
                      "start": str(START), "end": str(END), "count": len(rows),
                      "summary": summary(rows)}, ensure_ascii=False, indent=2))
    if args.inspect or args.apply:
        if not args.email:
            parser.error("--email diperlukan; akun tujuan harus dipastikan terlebih dahulu")
        database_action(args, rows)


if __name__ == "__main__":
    main()

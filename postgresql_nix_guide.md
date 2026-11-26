# Panduan PostgreSQL di Lingkungan Nix & Home Manager (macOS)

Kalau kamu pernah menginstal PostgreSQL lewat Nix di macOS lalu mencoba menyalakan servernya langsung dengan mengetik `pg_ctl start` di terminal, kamu mungkin pernah disambut oleh pesan error yang cukup membingungkan:

```text
FATAL: could not open directory "/etc/profiles/per-user/dniel/share/postgresql/timezonesets": No such file or directory
```
atau:
```text
could not open directory "/etc/profiles/per-user/dniel/lib": No such file or directory
```

Dokumentasi ini akan menceritakan **mengapa** hal itu bisa terjadi di balik layar arsitektur Nix, **bagaimana** konfigurasi Home Manager kita sekarang sudah menyelesaikannya secara otomatis untukmu, dan **apa** yang perlu kamu lakukan sehari-hari saat bekerja dengan database lokal.

---

## 1. Mengapa `pg_ctl` Bingung Saat Dipanggil Lewat Symlink Profil?

Untuk memahami akar masalahnya, mari kita lihat bagaimana **User Profile Packages (`home.packages`)** di Home Manager bekerja.

Ketika kamu mendaftarkan `postgresql_17` di dalam [home/packages.nix](./home/packages.nix), Nix mengunduh seluruh paket PostgreSQL (beserta folder `bin/`, `lib/`, dan `share/`-nya) ke dalam satu folder terisolasi di Nix Store, misalnya:
`/nix/store/<hash-unik>-postgresql-17.x/`

Agar kamu bisa mengetik `psql` atau `pg_ctl` dari terminal, Home Manager membuat sebuah **jembatan symlink** di profil penggunamu:
`/etc/profiles/per-user/dniel/bin/pg_ctl` ➔ menunjuk ke `/nix/store/<hash-unik>-postgresql-17.x/bin/pg_ctl`.

Nah, di sinilah keunikan `pg_ctl`: saat dijalankan, binary `pg_ctl` berusaha menebak di mana letak folder `lib/` dan `share/postgresql/` miliknya dengan cara **melihat lokasi tempat ia dipanggil (`argv[0]`), lalu mundur satu folder ke atas (`../lib` dan `../share`)**.
- Kalau kamu memanggilnya lewat symlink `/etc/profiles/per-user/dniel/bin/pg_ctl`, ia akan mencari folder `lib/` di `/etc/profiles/per-user/dniel/lib`—yang tentu saja tidak berisi library internal PostgreSQL!
- Sebaliknya, kalau `pg_ctl` dipanggil menggunakan **alamat lengkap aslinya di dalam `/nix/store/...-postgresql-17.x/bin/pg_ctl`**, ia akan mundur satu folder ke `/nix/store/...-postgresql-17.x/lib` dan menemukan seluruh library serta konfigurasi zona waktunya dengan sempurna.

---

## 2. Bagaimana Home Manager Kita Mengotomatiskannya?

Pada konfigurasi lama, kita terpaksa menyalin alamat `/nix/store/vp1q6bggwbzhzz6fkwsnzrnxn58n85n3-postgresql-17.9/bin/pg_ctl` secara manual ke dalam `~/.zshrc`. Cara lama itu punya kelemahan besar: setiap kali versi PostgreSQL di Nix diperbarui, *hash* di `/nix/store/` berubah dan alias manual kita langsung patah!

Sekarang, kita menyerahkan tugas pelacakan path tersebut langsung kepada Nix melalui dua file konfigurasi yang saling terhubung:

### A. Penetapan Lokasi Data Global (`PGDATA`) di [home/default.nix](./home/default.nix)
Di dalam blok `home.sessionVariables` pada [home/default.nix](./home/default.nix#L20), kita mendeklarasikan:
```nix
home.sessionVariables = {
  PGDATA = "${config.home.homeDirectory}/.local/share/postgresql";
  # ...
};
```
Karena variabel standar `PGDATA` ini sudah diekspor secara global ke seluruh sesi pengguna, semua perkakas PostgreSQL (`pg_ctl`, `initdb`, `pg_isready`) otomatis mengetahui bahwa data database kita tinggal di `~/.local/share/postgresql` tanpa perlu kita ketikkan flag `-D ~/.local/share/postgresql` berulang-ulang.

### B. Alias Dinamis Langsung ke Nix Store di [home/zsh.nix](./home/zsh.nix)
Di dalam blok `programs.zsh.shellAliases` pada [home/zsh.nix](./home/zsh.nix#L11-L18), kita menggunakan interpolasi variabel Nix `${pkgs.postgresql_17}`:
```nix
shellAliases = {
  pg_ctl     = "${pkgs.postgresql_17}/bin/pg_ctl";
  pg-start   = "${pkgs.postgresql_17}/bin/pg_ctl -l $PGDATA/server.log start";
  pg-stop    = "${pkgs.postgresql_17}/bin/pg_ctl stop";
  pg-status  = "${pkgs.postgresql_17}/bin/pg_ctl status";
  pg-restart = "${pkgs.postgresql_17}/bin/pg_ctl -l $PGDATA/server.log restart";
};
```
**Mengapa cara ini jauh lebih tangguh?**
Setiap kali kamu menjalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac`, Nix otomatis mengganti ekspresi `${pkgs.postgresql_17}` dengan alamat `/nix/store/<hash-terbaru>-postgresql-17.x` yang sedang aktif saat itu. Kamu tidak perlu lagi memedulikan berapa pun *hash* Nix Store-nya!

---

## 3. Penggunaan Sehari-hari di Terminal

Berkat kelima alias di atas, pengelolaan server PostgreSQL lokalmu sehari-hari menjadi sangat singkat:

1. **Menyalakan Server Database**:
   ```bash
   pg-start
   ```
   Perintah ini menyalakan PostgreSQL di latar belakang dan mencatat seluruh log aktivitas server ke dalam file `~/.local/share/postgresql/server.log`.

2. **Memeriksa Status Server**:
   ```bash
   pg-status
   ```
   Berguna untuk memastikan apakah server sedang menyala beserta nomor PID prosesnya.

3. **Memuat Ulang (Restart) Server**:
   ```bash
   pg-restart
   ```
   Gunakan ini setelah kamu mengubah pengaturan di `~/.local/share/postgresql/postgresql.conf` atau `pg_hba.conf`.

4. **Mematikan Server Database**:
   ```bash
   pg-stop
   ```

5. **Masuk ke Konsol Interaktif (`psql`) atau TUI (`lazysql`)**:
   ```bash
   psql -U dniel -d postgres
   ```
   Atau jika kamu ingin menjelajahi tabel secara visual lewat terminal, cukup panggil `lazysql` yang juga sudah terpasang di **User Profile Packages (`home.packages`)**.

---

## 4. Skenario Inisialisasi Awal (`initdb`) — Jika Folder Data Belum Ada

Jika suatu saat kamu baru pindah ke Mac baru atau sengaja menghapus folder `~/.local/share/postgresql` untuk mereset seluruh database dari nol, kamu cukup melakukan inisialisasi satu kali saja:

1. Pastikan folder induknya siap, lalu jalankan sub-perintah `pg_ctl initdb` (karena alias `pg_ctl` kita sudah menunjuk langsung ke binary di dalam Nix Store dan variabel `PGDATA` sudah disetel di environment, `pg_ctl` akan otomatis memanggil `initdb` dari folder Nix Store yang sama ke arah `$PGDATA`):
   ```bash
   mkdir -p "$PGDATA"
   pg_ctl initdb -o "--no-locale --encoding=UTF8 -U dniel"
   ```
2. Setelah inisialisasi selesai, nyalakan server dengan `pg-start` dan buat database default `postgres` jika belum ada:
   ```bash
   pg-start
   createdb -U dniel postgres
   ```

---

## 5. Troubleshooting PostgreSQL Lokal

### Kasus A: `pg-start` Gagal dengan Pesan `waiting for server to start.... stopped waiting`
* **Mengapa terjadi?** Biasanya ada tiga kemungkinan: port `5432` sedang dipakai oleh instansi PostgreSQL lain (misalnya dari container Docker/OrbStack), ada kesalahan sintaks di `postgresql.conf`, atau laptop mati mendadak sehingga file kunci `postmaster.pid` lama masih tertinggal.
* **Cara mendiagnosis**:
  Langsung baca 20 baris terakhir dari file log server kita:
  ```bash
  tail -n 20 "$PGDATA/server.log"
  ```
  - Jika log mengatakan **`lock file "postmaster.pid" already exists`**, pastikan terlebih dahulu bahwa memang tidak ada proses `postgres` yang sedang berjalan (`ps aux | grep postgres`). Jika benar-benar tidak ada proses yang hidup, hapus file PID yatim tersebut (`rm "$PGDATA/postmaster.pid"`) lalu jalankan `pg-start` lagi.
  - Jika log mengatakan **`Address already in use`**, cek proses apa yang menduduki port 5432 dengan `lsof -i :5432`.

### Kasus B: Setelah Upgrade Mayor PostgreSQL (Misalnya dari PostgreSQL 17 ke 18)
* **Mengapa terjadi?** Format penyimpanan biner di dalam folder `$PGDATA` terikat pada versi mayor PostgreSQL. Jika suatu hari di masa depan kita mengganti `postgresql_17` menjadi `postgresql_18` di [home/packages.nix](./home/packages.nix) dan [home/zsh.nix](./home/zsh.nix), server versi 18 akan menolak membaca folder `$PGDATA` versi 17 secara langsung.
* **Solusinya**: Sebelum menaikkan versi mayor di Nix, lakukan backup database pentingmu dengan `pg_dumpall > backup.sql`, matikan server lama (`pg-stop`), pindahkan folder data lama (`mv "$PGDATA" "${PGDATA}_v17_backup"`), lakukan rebuild Nix, jalankan `pg_ctl initdb`, lalu impor kembali `psql -d postgres -f backup.sql`.

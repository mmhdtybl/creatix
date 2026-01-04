# creatix

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


# Creatix 🎨
**Creatix** adalah aplikasi *social-gallery* berbasis Flutter yang dirancang khusus untuk para desainer memamerkan karya mereka. Dengan integrasi Supabase sebagai backend, aplikasi ini menawarkan pengalaman yang cepat, aman, dan responsif baik di platform Mobile maupun Web.

---

## ✨ Fitur Utama
* **👤 Manajemen Profil**: Pengguna dapat memperbarui nama tampilan dan mengunggah foto profil. Sistem ini sudah dioptimalkan untuk menangani upload file baik di Android/iOS maupun Web (Tanpa error _Namespace).
* **🖼️ Masonry Design Gallery**: Tampilan beranda menggunakan *staggered grid layout* yang elegan, mirip dengan Pinterest, untuk menampilkan karya desain secara dinamis.
* **📥 Download Instan**: Pengguna dapat mengunduh karya desain favorit langsung ke galeri HP mereka hanya dengan satu klik (Khusus Mobile).
* **💾 Sistem Koleksi**: Simpan desain yang menginspirasi ke dalam folder koleksi pribadi (tersimpan di Database Supabase).
* **🔐 Autentikasi Aman**: Menggunakan Supabase Auth untuk sistem login dan manajemen sesi pengguna.

---

## 🚀 Teknologi yang Digunakan
* **Frontend**: Flutter (Dart)
* **Backend**: [Supabase](https://supabase.com/) (PostgreSQL, Storage, & Auth)
* **UI/UX**: Google Fonts (Poppins), Flutter Staggered Grid View
* **Library Utama**: 
    * `supabase_flutter` untuk koneksi database.
    * `image_picker` untuk akses galeri.
    * `gal` untuk fitur penyimpanan gambar ke galeri sistem.

---

## 🛠️ Cara Menjalankan Proyek
1. **Clone repositori ini:**
   ```bash
   git clone [https://github.com/username_anda/creatix.git](https://github.com/mmhdtybl/creatix.git)
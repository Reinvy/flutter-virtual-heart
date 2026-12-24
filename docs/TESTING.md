# TESTING — Strategi, Command, dan Checklist

## 1. Command

```bash
make check        # analyze + test + check-docs + gen-check
make setup        # fvm flutter pub get
make gen          # build_runner (regenerasi ObjectBox)
make gen-check    # regen + git diff binding (deteksi drift)
make analyze
make test
make check-docs
make apk          # flutter build apk --debug
```

Setara tanpa Make: `fvm flutter analyze`, `fvm flutter test`,
`fvm dart run tool/check_docs.dart`, `fvm dart run build_runner build --delete-conflicting-outputs`,
`fvm flutter build apk --debug`.

Test ObjectBox membutuhkan library native di host:

```bash
bash <(curl -s https://raw.githubusercontent.com/objectbox/objectbox-dart/main/install.sh)
OBJECTBOX_LIB_DIR=$PWD fvm flutter test test/core/objectbox_settings_test.dart
```

Tanpa library native, test tersebut **di-skip** di mesin lokal (bukan dihapus). Di CI
(`CI=true`) library wajib ada — test **gagal** bila tidak, supaya regresi persistensi tidak lolos
diam-diam.

## 2. Inventaris test

| File | Cakupan |
| --- | --- |
| `test/core/app_strings_test.dart` | tabel kunci baru ID/EN, copy privasi/age gate, daftar notifikasi, plural Inggris |
| `test/core/content_safety_test.dart` | gate input/output, `SafetyRedirect`, kategori `personaBreak` |
| `test/core/date_formatter_test.dart` | `DateFormatter`: locale bulan ID/EN, timestamp masa depan, `isSameDay` |
| `test/core/design_contrast_test.dart` | kontras teks ≥ 4.5:1 & kontrol non-teks WCAG 1.4.11 ≥ 3.0:1 (`outline`, `Switch`, `moodColor`, `SnackBar`) di seluruh 8 palet |
| `test/core/double_back_exit_scope_test.dart` | `DoubleBackExitScope`: tekan back 2x untuk keluar, kadaluarsa jendela, intersep, `canPop` |
| `test/core/entity_enum_clamp_test.dart` | clamping index enum rusak pada semua entity ObjectBox (termasuk `AiProviderProfile`, `CloudSpeechConfig`, `AppSettings.aiMode`) + `normalized()` & `hasSameValues` |
| `test/core/memory_extractor_test.dart` | `MemoryExtractor`: `NONE`, parser toleran (bullet/nomor/bold/`FAKTA:`/alias kategori ID), tolak placeholder, tanpa contoh parrotable |
| `test/core/memory_fact_merger_test.dart` | `mergeFacts`: non-mutating clone, pembersihan duplikat lama, key case-insensitive, refresh `lastReferencedAt`, duplikat batch, `maxFacts <= 0`, eviksi disjoint |
| `test/core/model_catalog_test.dart` | katalog LLM (`tryModelOptionByFileName`, `contextWindow`, `minRamGb`, `isReasoning`), pemetaan tipe engine, katalog speech |
| `test/core/model_error_test.dart` | `classifyModelError` (exception bertipe `flutter_edge_ai` & `GenkitException`, regex batas kata HTTP, bebas false positive `/storage/emulated/0/`) |
| `test/core/model_service_lock_test.dart` | `AsyncFifoLock` serialisasi FIFO dan pelepasan kunci saat error |
| `test/core/mood_service_test.dart` | `MoodService`: sentimen ID/EN, negasi, tawa berulang, `longing`, bobot user 1.5×, peluruhan waktu, `clock` injeksi, clamp `NaN` |
| `test/core/notification_time_test.dart` | `nextInstanceOf` (hari ini/besok/akhir bulan/clamping, `Asia/Jakarta`) & `resolveFallbackLocation` (offset zona waktu) |
| `test/core/objectbox_settings_test.dart` | persistensi **semua** field `AppSettings` (termasuk `aiMode`, `activeCloudProfileId`, Cloud speech backends) + `normalized()` |
| `test/core/prompt_builder_test.dart` | batas karakter prompt Lokal & `PromptLimits.forCloud`, `buildCloudMessages` turn alternation, 12–100 fakta, sanitasi, pesan blokir, `selectMemoryFacts` |
| `test/core/router_guard_test.dart` | matriks `resolveRedirect` (gate, `/privacy`, `/model-download`, `/hub`) |
| `test/core/speech_mapping_test.dart` | `resolveQwen3Language` (pemetaan BCP-47/ISO-639-1 → `qwen3SupportedLanguages`, fallback `'auto'`) & `SttService.systemLocale` |
| `test/core/wav_pcm_test.dart` | parser WAV: chunk `LIST`/`JUNK`, padding ganjil, tanpa `data` |
| `test/services/ai_provider_key_isolation_test.dart` | isolasi API key BYOK: prioritas key khusus speech, pencocokan host endpoint LLM reuse (mencegah kebocoran DeepSeek/OpenRouter/xAI ke OpenAI/Groq) |
| `test/services/provider_config_builder_test.dart` | normalisasi URL Anthropic/Google, sanitizer opsi Anthropic/Gemini/OpenAI, speech options |
| `test/services/elevenlabs_plugin_test.dart` | `ElevenLabsGenkitPlugin` TTS/STT via Genkit + `MockClient`, `fetchVoices` (+ cancel/timeout), `wrapPcmAsWav`, pemetaan HTTP 401/429 |
| `test/services/genkit_cloud_client_test.dart` | `GenkitCloudClient` streaming SSE & unary, `CompatHttpClient` mid-stream cancel, header case-insensitive `fetchAvailableModels`, Cloud TTS/STT |
| `test/services/notification_lifecycle_test.dart` | `NotificationNotifier.applySettings` (channel terlokalisasi, pesan pagi personal, izin ditolak), `handleCheckin`, `AppLifecycleObserver` (stop TTS/cancel STT pada background/inactive) |
| `test/services/settings_service_test.dart` | `AppSettingsNotifier`: transaksi atomik `deleteAllConversations`/`resetPersonaData`, `resetAllData` (`knownKeys` BYOK + pertahankan model lokal) |
| `test/features/chat/chat_bubble_test.dart` | kapsul user solid, editorial thread AI tanpa `IntrinsicHeight`, timestamp, badge suara & keamanan, speaker, gambar disanitasi |
| `test/features/chat/chat_flow_test.dart` | `InputBar` `isVoice`, `retryLastResponse` (+ guard pesan terblokir), deflection `isBlocked=true`, `safeUtf16Prefix`/`safeUtf16Tail`, `deleteMessage`, stamping fakta cocok, `previousSummary`, `cancelGeneration`, mode Cloud BYOK & HTTP 401 |
| `test/features/chat/chat_screen_test.dart` | quick starters, pemisah tanggal, long-press Salin/Ulangi/Hapus, Scroll-to-Bottom FAB, `_StreamingSlot`, dialog konfirmasi timpa draft |
| `test/features/chat/input_bar_test.dart` | hint, kirim, batas 2000 & `maxLength` dinamis Cloud, counter, tombol stop, HUD rekam suara + timer + Batal, `isTranscribing`, shortcut `Ctrl+Enter` |
| `test/features/hub/companion_hub_screen_test.dart` | sapaan waktu, intensitas mood `%`, shuffle starter kontekstual → input chat, snapshot Cloud/Lokal → `/model-download`, 480dp @ 2.0x no-overflow |
| `test/features/memory/memory_screen_test.dart` | empty state, badge kapasitas `N / 50`, filter chip kategori, pencarian instan, tambah/edit fakta, detail sheet, & swipe-hapus dengan Undo |
| `test/features/model/cloud_provider_editor_test.dart` | searchable `_ModelPickerSheet`, validasi JSON header & Anthropic `thinkingBudget >= 1024`, `maxPromptChars >= 6000`, `syncActiveCloudProfile` |
| `test/features/model/model_download_screen_test.dart` | tab Lokal/Cloud, badge RAM, HF token toggle & gated prompt, banner `switchToLocalMode`, kartu model kustom, CTA Lanjut ke Beranda |
| `test/features/model/model_error_text_test.dart` | setiap `ModelErrorKind` (termasuk `timeout`/`invalidConfig`) punya pesan ID/EN |
| `test/features/navigation/main_shell_test.dart` | 4-tab `MainShellScaffold` (320 dp, 2.0x textScale, `SemanticsAction.tap`, `NavigationRail` ≥ 600dp, sinkron `activeShellTabProvider` & back navigation) |
| `test/features/onboarding/age_gate_test.dart` | teks ID/EN, toggle bahasa ID/EN, semantics badge `13+`, konfirmasi `isAgeVerified`, tautan privasi, & double-back exit |
| `test/features/onboarding/onboarding_screen_test.dart` | 3 halaman, header stabil di halaman 3, indikator langkah klik, reduced motion, & back antar halaman |
| `test/features/onboarding/splash_screen_test.dart` | layar mungil 2.0x no-overflow, semantics loading, navigasi ke `/age-gate`, `/hub`, & `/model-download?auto=1` |
| `test/features/persona/persona_flow_test.dart` | `PersonaNotifier.save()` deduplikasi atomik, `PersonaSetupScreen` validasi & avatar per gender, `PersonaEditSheet` `_hasChanges` hobi, `HobbyChip` 320dp @ 2.0x |
| `test/features/settings/cloud_speech_sheet_test.dart` | `CloudSpeechConfigSheet`: draft toggle `reuseLlmKey` untuk Tes Suara, hapus key tersimpan, dedup suara akun ElevenLabs vs preset, label format OpenAI, tooltip eye, error simpan secret |
| `test/features/settings/privacy_screen_test.dart` | judul, 5 kartu kebijakan privasi Atelier, dan tombol kembali (ID + EN) |
| `test/features/settings/section_overflow_test.dart` | seluruh 7 section Settings (`320 dp` × `1.0x` & `2.0x`), tema Romantic/Dark, Model Cloud BYOK & Voice, `CloudProviderEditorSheet`, dan `CloudSpeechConfigSheet` |
| `test/features/settings/settings_flow_test.dart` | rollback toggle notifikasi, dialog interval check-in bercentang + Batal, catatan bahasa Mixed, badge status live `ModelSection`, & `SettingsPermissionRow` adaptif di 320dp @ 2.0x |

**Gap yang diketahui** (lihat `KNOWN_ISSUES.md`): inferensi lokal end-to-end (butuh file model),
panggilan API live ke server pihak ketiga dengan key asli (Google/Anthropic/OpenAI/ElevenLabs),
playback/rekaman audio plugin native, dan notifikasi OS tetap butuh verifikasi di perangkat nyata.

## 3. Apa yang harus dites saat mengubah sesuatu

| Perubahan | Test minimal |
| --- | --- |
| Fungsi murni (`PromptBuilder`, `resolveRedirect`, `pcmFromWav`, `nextInstanceOf`) | unit test di `test/core/` |
| Controller/state (`ChatNotifier`, `AppSettingsNotifier`) | unit test dengan provider di-override |
| Entity/skema | regen binding + `objectbox_settings_test` (bila field AppSettings) |
| Katalog/string | `model_catalog_test`, `app_strings_test` |
| UI widget | widget test bila ada perilaku (bukan sekadar snapshot) |
| Dependency/API baru | jalankan `make check` + `make apk` bila Android tersentuh |

Jangan menulis test yang hanya menguji wiring, memantulkan mock, atau menghitung panjang list.
Bug yang diperbaiki sebaiknya mendapat regression test (contoh: parser WAV, persistensi settings).

## 4. CI

`.github/workflows/ci.yml` menjalankan pada setiap push/PR:

1. `flutter pub get`
2. `bash <(curl -s .../objectbox-dart/main/install.sh)` (library native ObjectBox)
3. `dart run build_runner build --delete-conflicting-outputs`
4. `git diff --exit-code -- lib/objectbox.g.dart lib/objectbox-model.json` (drift generated)
5. `flutter analyze`
6. `flutter test` dengan `CI=true` + `OBJECTBOX_LIB_DIR=$GITHUB_WORKSPACE`
7. `dart run tool/check_docs.dart`

CI memakai Flutter 3.50.1 + JDK 17. Test ObjectBox **berjalan** di CI; bila library native hilang,
test gagal (bukan skip). `make check` menjalankan langkah yang sama secara lokal, termasuk
`gen-check`.

## 5. Checklist manual (perangkat Android)

- [ ] Install model default dari layar model (progress berjalan, bisa dibatalkan).
- [ ] Upload file `.litertlm`/`.task` dengan nama kustom → model dikenali setelah restart.
- [ ] Chat streaming: token muncul bertahap, typing indicator hilang di akhir.
- [ ] Stop generation: tekan tombol stop saat AI menjawab → jawaban parsial tersimpan + banner.
- [ ] Ganti model dari Settings → Model AI: model lain terpasang, chat memakai model baru.
- [ ] Gate keamanan: pesan terlarang → deflection tampil, tidak ada jawaban model.
- [ ] STT: rekam → transkrip masuk ke input, terkirim dengan flag voice.
- [ ] TTS: aktifkan di Settings → tombol speaker di bubble; ganti model suara berfungsi.
- [ ] Notifikasi pagi: atur jam, tutup app, verifikasi muncul pada jam lokal perangkat.
- [ ] Check-in: pilih interval 1/3/6/12 jam, matikan layar, verifikasi waktu munculnya.
- [ ] Izin notifikasi ditolak → sakelar menolak aktif + SnackBar panduan.
- [ ] Ekspor chat: dialog simpan OS muncul, file bisa dibuka dari pengelola file.
- [ ] STT izin ditolak → SnackBar dengan aksi "Buka Pengaturan".
- [ ] Tap notifikasi saat app tertutup → langsung ke chat (setelah setup selesai).
- [ ] Dark/light/system theme tanpa warna token yang salah.
- [ ] Memori: fakta baru muncul, edit/hapus berfungsi, `lastReferencedAt` bertambah.
- [ ] Reset persona mengosongkan memori/mood; Reset semua data menghapus profil Cloud BYOK & API
      key terenkripsi, kembali ke gerbang usia, dan model lokal tetap terpasang.
- [ ] Cloud BYOK LLM: tambah profil Google Gemini / Anthropic-compatible / OpenAI-compatible, uji
      **Test Connection** + **Fetch Models**, aktifkan, kirim chat streaming, tekan stop saat
      streaming, dan ubah parameter (temperature/maxOutputTokens/customSystemPrompt).
- [ ] Cloud Speech: konfigurasi ElevenLabs (muat suara akun, tes suara, playback TTS + STT Scribe),
      OpenAI-compatible / Groq Whisper STT, serta Google Gemini TTS/STT secara independen.
- [ ] Rotasi/keluar-masuk layar memory/settings menghentikan audio yang sedang diputar.

iOS, macOS, dan desktop **belum** masuk checklist ini karena belum terverifikasi di lingkungan
Linux tanpa Xcode.

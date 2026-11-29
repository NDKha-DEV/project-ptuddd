# M1 Implementation Plan — TLU B1 Daily

## 1. Scope M1-01 — Supabase Foundation

Trạng thái: **Done** (đã commit trong `a8d9001`).

Mục tiêu: thay nền tảng Firebase tạm bằng Supabase Flutter SDK, khởi tạo `SupabaseClient` từ cấu hình môi trường, giữ nguyên Provider, GoRouter, theme và UI hiện tại.

### Đã làm

- Thêm `supabase_flutter: ^2.18.3`; gỡ `firebase_core`, `firebase_auth`, `cloud_firestore`.
- Xóa `lib/core/services/firebase_bootstrap.dart`; thay bằng `lib/core/services/supabase_bootstrap.dart`.
- Đọc cấu hình qua `String.fromEnvironment` trong `lib/core/config/app_env.dart`:
  - `SUPABASE_URL`
  - `SUPABASE_PUBLISHABLE_KEY`
- `main.dart` gọi `SupabaseBootstrap.init()` trước `runApp()`.
- `AuthProvider` đổi tham số `firebaseReady` → `supabaseReady`; routing/UI giữ nguyên.
- Bỏ class `FirestoreCollections` không còn dùng; không thay bằng schema Supabase.
- Thêm test khởi tạo client: `test/core/services/supabase_bootstrap_test.dart`.

### Ngoài phạm vi M1-01

Không triển khai: Auth flows (login/register), Google OAuth, database schema/RLS, Storage, upload file, profile data, settings UI, reminder, dark-mode toggle.

## 2. Cấu hình môi trường

Không lưu key trong source. Truyền khi chạy/build:

```bash
flutter run \
  --dart-define=SUPABASE_URL=<https://project-ref.supabase.co> \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

Có thể dùng file local bị gitignore, ví dụ `.env.json`:

```json
{
  "SUPABASE_URL": "<https://project-ref.supabase.co>",
  "SUPABASE_PUBLISHABLE_KEY": "<publishable-key>"
}
```

sau đó:

```bash
flutter run --dart-define-from-file=.env.json
```

Chỉ dùng **publishable key**. Không dùng service_role key/secret key và không commit file cấu hình chứa giá trị thật.

## 3. Kiểm tra M1-01

| Kiểm tra | Kết quả |
|---|---|
| `flutter pub get` | Thành công; lock có `supabase_flutter 2.18.3`; không còn entry Firebase. |
| `flutter analyze` | `No issues found!` |
| `flutter test` với dart-define | `All tests passed!` (3 tests, gồm test khởi tạo Supabase). |
| `GET /auth/v1/settings` với publishable key | `HTTP 200` — project reachable và key hợp lệ. |
| `GET /rest/v1/` | `HTTP 401` — không có bảng/schema nào được triển khai; nằm ngoài M1-01. |
| `flutter build apk --debug` | Chưa chạy được: máy hiện tại không có Android SDK (`ANDROID_HOME`). |
| Secret trong source/Git | Không có URL/key thật nào được ghi vào file tracked. |

## 4. Scope M1-02 — Auth State Foundation

Trạng thái: **Done** (đã commit trong `a8d9001`).

### Đã làm

- `AuthProvider` đăng ký `Supabase.instance.client.auth.onAuthStateChange` và đọc `currentSession` trong `initialize()`.
- State công khai: `user`, `uid`, `isSignedIn`, `isInitializing`, `isLoading`, `error`.
- `signOut()` gọi `Supabase.instance.client.auth.signOut()`; bỏ hoàn toàn `signInAsGuest`.
- `main.dart` tạo `AuthProvider`, `await initialize()` trước `runApp()`.
- Giữ nguyên GoRouter; chỉ thêm nhánh `isInitializing` để không redirect nhầm lúc session đang được khôi phục.
- `LoginScreen` vô hiệu hóa nút guest, chờ M1-03; không còn auth giả trong UI.
- Thêm scaffold Windows (`windows/`) để chạy thử desktop theo nghiệm thu.

### Ngoài phạm vi M1-02

Không triển khai Login/Register UI, Google OAuth, Forgot Password, schema/RLS, Storage, settings/profile UI.

## 5. Kiểm tra M1-02

| Kiểm tra | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 5 tests (bootstrap, khởi tạo provider, stream auth, redirect/login, 5 tab). |
| `flutter run -d windows` với dart-define | Build `tlu_b1_daily.exe` thành công; log `Supabase init completed`; app chạy đến khi tool ngắt phiên. |
| Guest/mock auth | Không còn `signInAsGuest`, không còn uid `'guest'`. |
| Routing/UI | Giữ `AppRoutes`, `GoRouter`, `HomeShell`, `LoginScreen`, `ProfileScreen`; chỉ sửa redirect lúc initializing và nút guest. |
| Secret | Không có URL/key thật trong file tracked. |
| Session persistence/logout | Implementation có từ M1-02; đã xác minh thực tế tại M1-04. |

## 6. Scope M1-03 — Login/Register email/password

Trạng thái: **Done** (chưa commit).

### Đã làm

- `AuthProvider` thêm `signInWithPassword({email, password})` và `signUp({email, password})`: loading/error/notice, chặn submit lặp, map lỗi Supabase thường gặp.
- `signUp()` phân biệt có session (đăng ký xong vào app) và `session == null` (cần xác nhận email); thông báo qua `notice`.
- Thêm `AuthFormMode` và `AuthForm` dùng chung cho login/register: validate email, mật khẩu >= 6, xác nhận mật khẩu, hiển thị error/notice, vô hiệu hóa nút khi loading.
- `LoginScreen` dùng `AuthForm` thay placeholder; thêm `RegisterScreen`.
- Thêm `AppRoutes.register`; `GoRouter` cho phép `/login` và `/register` khi chưa signed in, redirect cả hai về home khi đã signed in.
- Thêm test form/provider/navigation và test signIn thật với thông tin sai (có dart-define); cập nhật widget test cũ.

### Ngoài phạm vi M1-03

Không triển khai Google OAuth, Forgot Password, Profile/Settings, schema/RLS, Storage.

## 7. Kiểm tra M1-03

| Kiểm tra | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 10 tests (bootstrap, signIn thật với sai thông tin, provider, auth form, redirect/navigation, 5 tab). |
| `flutter run -d windows` với dart-define | Build `tlu_b1_daily.exe` thành công; log `Supabase init completed`; app chạy ổn định đến khi tool ngắt phiên. |
| SignIn qua Supabase thật với sai thông tin | `All tests passed!`: trả `false`, có error, không throw. |
| Đăng ký thành công bằng tài khoản thật | Chưa chạy: không tạo tài khoản thật để tránh side effect; luồng `signUp` đã được kiểm tra ở mức gọi API/xử lý error/notice. Đăng nhập thành công đã xác minh thực tế tại M1-04. |
| Secret trong source/Git | Không có URL/key thật nào được ghi vào file tracked. |

## 8. Scope M1-04 — Session Persistence & Logout

Trạng thái: **Done** — implementation hoàn thành từ M1-02; M1-04 không cần bổ sung code.

### Đã làm

- Session persistence dùng implementation của M1-02: `SupabaseBootstrap.init()`, `currentSession` và `onAuthStateChange` trong `AuthProvider`.
- Logout dùng `AuthProvider.signOut()` từ M1-02, gọi `Supabase.instance.client.auth.signOut()`.
- Không phát sinh code mới trong M1-04; chỉ kiểm thử thực tế trên ứng dụng.

### Ngoài phạm vi M1-04

Không thay đổi Login/Register, Google OAuth, Forgot Password, Profile/Settings, schema/RLS, Storage.

## 9. Kiểm tra M1-04

| Kiểm tra | Kết quả |
|---|---|
| Đăng nhập thành công | Đã xác minh trên ứng dụng: đăng nhập bằng tài khoản Supabase thành công. |
| Duy trì session sau khi mở lại app | Đã xác minh: đóng app hoàn toàn rồi mở lại, session vẫn được duy trì. |
| Logout thành công | Đã xác minh: `signOut()` đăng xuất thành công. |
| Điều hướng sau logout | Đã xác minh: app điều hướng về màn Login. |
| Không tự khôi phục sau logout | Đã xác minh: đóng/mở app lại sau logout, không tự khôi phục phiên đăng nhập. |

Tổng kết: M1-04 Done; implementation có từ M1-02, không bổ sung code, đã xác minh hành vi thực tế trên ứng dụng.

## 10. Scope M1-05 — Google OAuth + Native Redirect

Trạng thái: **Triển khai xong ở mức code/UI** — chưa xác minh native callback trên thiết bị/emulator Android.

### Đã làm

- `AuthProvider.signInWithGoogle()` gọi `Supabase.instance.client.auth.signInWithOAuth(OAuthProvider.google, redirectTo: AppConstants.oauthRedirectTo)`.
- Dùng lại `onAuthStateChange` hiện tại; không tạo session manager hay routing architecture mới. `isGoogleSignInPending` chặn OAuth request lặp; timeout 2 phút chỉ giải phóng pending UI, không hủy browser OAuth và notice nêu rõ phiên vẫn có thể cập nhật khi quay lại; lỗi callback đi qua `_handleAuthError`.
- `SupabaseBootstrap.init()` khai báo rõ `FlutterAuthClientOptions(detectSessionInUri: true, authFlowType: AuthFlowType.pkce)` để SDK xử lý deep link callback.
- `LoginScreen`/`AuthForm` thêm divider `OR` và nút `Continue with Google` chỉ ở chế độ login; `RegisterScreen` giữ nguyên.
- Android manifest thêm custom scheme `vn.edu.tlu.nhom04.tlu-b1-daily://login-callback` và tắt Flutter deep linking để `app_links` của Supabase xử lý callback.
- Không thêm dependency OAuth, không dùng Firebase, không lưu Client Secret trong Flutter/Git/docs.

### Ngoài phạm vi M1-05

Không triển khai Profile, Forgot Password, Settings, database schema/RLS hoặc module M2-M5.

## 11. Cấu hình cần thao tác thủ công

### Google Cloud Console

1. Tạo/chọn OAuth client loại **Web application** cho project dùng làm backend Supabase.
2. Trong **Authorized redirect URIs**, thêm `https://<PROJECT_REF>.supabase.co/auth/v1/callback` (thay `<PROJECT_REF>` bằng project ref của Supabase).
3. Cấu hình OAuth consent screen theo policy của project.
4. Lấy `Client ID` và `Client secret`; chỉ dán vào Supabase Dashboard, không ghi vào Flutter/Git/docs.

### Supabase Dashboard

1. Authentication → Providers → Google: bật provider và dán Client ID/Client Secret từ Google Cloud.
2. Authentication → URL Configuration → Additional Redirect URLs: thêm `vn.edu.tlu.nhom04.tlu-b1-daily://login-callback`.
3. Không dùng service_role key cho Flutter; ứng dụng chỉ dùng publishable key.

### Flutter/Android

- Scheme/host trong `android/app/src/main/AndroidManifest.xml` phải khớp `AppConstants.oauthRedirectTo`.
- Không cần dart-define mới cho redirect URI; đây là callback public, không phải secret.
- Windows chạy luồng OAuth qua browser; native callback chỉ được cấu hình cho Android và chưa thử trên thiết bị/emulator.

## 12. Kiểm tra M1-05

| Kiểm tra | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 14 tests (bootstrap, signIn thật với sai thông tin, provider/Google guard, OAuth pending/timeout/auth state, auth form/Google button, redirect/navigation, 5 tab). OAuth pending/timeout chỉ chạy thật khi có dart-define Supabase; không có config vẫn pass nhưng skip nội bộ. |
| `flutter run -d windows` với dart-define | Build `tlu_b1_daily.exe` thành công; log `Supabase init completed`; app chạy đến khi tool ngắt phiên. |
| Google OAuth end-to-end | Chưa chạy: cần Google Cloud/Supabase provider được cấu hình và thiết bị Android để xác minh callback. |
| Android native redirect | Chưa xác minh trên thiết bị/emulator; chỉ khai báo manifest và redirect URL trong code/config. |
| build APK | Không chạy theo yêu cầu; môi trường hiện tại cũng không có Android SDK. |

## 13. Scope M1-06 — Forgot Password / Password Recovery

Trạng thái: **Triển khai xong ở mức code/UI** — chưa xác minh E2E vì cần cấu hình Supabase Dashboard/email provider và thiết bị Android.

### Đã làm

- Login có link `Quên mật khẩu?` dẫn tới `/forgot-password`; form nhập email, validate, loading/error/notice, disable submit lúc đang request và nút quay lại Login.
- `AuthProvider.sendPasswordResetEmail(email)` gọi `resetPasswordForEmail(email, redirectTo: AppConstants.oauthRedirectTo)`; notice thành công trung tính, không tiết lộ email có tồn tại tài khoản hay không.
- Dùng lại deep link `vn.edu.tlu.nhom04.tlu-b1-daily://login-callback` của M1-05; không thêm redirect URI hay dependency mới.
- `AuthProvider` nhận `AuthChangeEvent.passwordRecovery` qua `onAuthStateChange` hiện tại để đánh dấu `isPasswordRecovery`; không tạo session manager mới.
- Router allowlist `/forgot-password` và `/reset-password`; khi có recovery session, mọi route auth/home chuyển về `/reset-password`; route này tự về `/forgot-password` nếu không còn recovery state để tránh redirect loop.
- `/reset-password` có password + xác nhận, dùng lại rule tối thiểu 6 ký tự và kiểm tra khớp của AuthForm; `updatePassword` gọi `updateUser(UserAttributes(password: ...))`, sau đó sign out và đưa về `/login` với notice `Mật khẩu đã được cập nhật. Vui lòng đăng nhập lại.`
- Lỗi recovery được map riêng: link hết hạn (`otp_expired`, `flow_state_expired`), link/session không hợp lệ (`bad_code_verifier`, `flow_state_not_found`), trùng mật khẩu, cần đăng nhập lại; stream error cũng xóa recovery flag.

### Ngoài phạm vi M1-06

Không đổi Login/Register/Google OAuth, session persistence, logout, schema/RLS, Profile/Settings hoặc module M2-M5. Không refactor kiến trúc redirect/auth hiện tại.

## 14. Cấu hình recovery cần thao tác thủ công

### Supabase Dashboard

1. Authentication → URL Configuration → Additional Redirect URLs: đảm bảo có `vn.edu.tlu.nhom04.tlu-b1-daily://login-callback`.
2. Authentication → Templates → Recovery: dùng link do Supabase sinh (`{{ .ConfirmationURL }}`) với redirect URI trên.
3. Bật email provider và lưu ý rate limit khi gửi email thật.

### Android/iOS

- Android: giữ nguyên manifest intent filter của M1-05; scheme/host phải khớp `AppConstants.oauthRedirectTo`.
- PKCE verifier dùng chung storage key giữa OAuth và recovery trên Supabase Flutter; không mở đồng thời Google OAuth và recovery trên cùng thiết bị.
- iOS: chưa có `CFBundleURLTypes`; recovery trên iOS chưa chạy được khi chưa thêm URL scheme. Không thuộc phạm vi xác minh hiện tại.

## 15. Kiểm tra M1-06

| Kiểm tra | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 20 tests (bootstrap, signIn thật với sai thông tin, provider/Google guard, OAuth pending/timeout/auth state, forgot/reset validation, recovery state/routing, login/register/redirect/5 tab). |
| `flutter test` với dart-define Supabase | `All tests passed!` — 20 tests; OAuth pending/timeout chạy thật, recovery vẫn dùng fake/stream injected. |
| Recovery email → click link → đổi mật khẩu → login lại | **Chưa verified**: cần Supabase Dashboard/email provider cấu hình và thiết bị Android để mở link thật. |
| Android native callback cho recovery | **Chưa verified** trên thiết bị/emulator; chỉ dùng lại cấu hình đã khai báo ở M1-05. |
| build APK | Không chạy theo yêu cầu. |

## 16. Scope M1-07 — Profile model, Repository và Supabase Database

Trạng thái: **Applied và remotely verified ở mức schema/RLS/trigger; remote CRUD runtime chưa verified** — chưa đánh dấu fully completed vì chưa có test account/fixture được chỉ định để kiểm thử persistence E2E.

### Trạng thái triển khai Supabase thực tế

- **Project target**: `igvzfugdirniyxryvmdb` (`tlu-b1-daily`), xác nhận qua `npx supabase projects list` (cột LINKED) và target của CLI. Không log token/secret.
- **Implemented locally**: model/repository/provider/wiring, migration `supabase/migrations/20261129_m1_07_profiles.sql` và 12 unit tests giữ nguyên từ task trước; không viết lại hay refactor.
- **Migration history trước apply**: local chỉ có `20261129`; remote chưa có migration này. Remote chưa có `public.profiles`, function/trigger `updated_at`; không có schema drift và không có migration ngoài M1-07 cần apply.
- **Migration status**: **Applied**. `npx supabase db push --remote --yes` → `Finished supabase db push`, chỉ apply `20261129_m1_07_profiles.sql`. Sau đó `npx supabase migration list --remote` cho local/remote cùng `20261129`. Không dùng `db reset`, không drop/recreate bảng, không xóa dữ liệu.
- **Remote schema**: verified qua `db query --remote --read-only` — 8 cột đúng kiểu/nullability, `daily_goal_minutes default 30`, `created_at/updated_at default now()`, PK `profiles_pkey`, FK `profiles_id_fkey → auth.users(id) ON DELETE CASCADE`.
- **Remote RLS**: verified — `relrowsecurity = true`; 3 policy `profiles_*_own` cho `authenticated`, SELECT/INSERT có điều kiện `auth.uid() = id`, UPDATE có cả `USING` và `WITH CHECK`; `DELETE` policy count = 0. Đây là verification định nghĩa/policy trên remote, chưa phải runtime ownership test với 2 user thật.
- **Remote trigger**: verified — `profiles_set_updated_at` enabled (`O`), `BEFORE UPDATE ON public.profiles`, function gán `new.updated_at = now()`. Ngoài ra đã chạy transaction kiểm tra runtime: insert/update một row tạm rồi rollback, `rows_checked = 1`, `trigger_overrode_sentinel = true`; sau rollback `profiles count = 0`.
- **Remote CRUD/persistence**: chưa chạy vì không có test account/fixture được chỉ định. Table hiện có 0 row; có 1 auth user nhưng không tạo/sửa profile thật để test. Unit test mock không được tính là bằng chứng Supabase persistence.
- **Link artifact**: CLI tạo thư mục link tạm ở root workspace để thao tác remote; đã xóa sau khi verify, không lưu config/secret vào repo.

### Audit trước khi implement

- Branch `feature/nhom04-65ktpm/M1-auth`; baseline `flutter analyze` sạch và `flutter test` pass 67 tests.
- Có sẵn `SupabaseBootstrap`, `AppEnv`, `AuthProvider`, `MultiProvider` và quy ước inject dependency qua constructor (`authStateStream`, `supabaseReady`, `SupabaseClient?`). Tái sử dụng các thành phần này, không tạo session manager/service layer mới.
- `features/profile` chỉ có `profile_screen.dart` placeholder; chưa có model, repository, provider hay field profile nào khác trong repo.
- Không có file SQL/migration nào trong repository; không có schema `profiles` để tái sử dụng. Không phát hiện conflict schema nghiêm trọng.
- Không thêm package mới; Django/Dart SDK hiện có (`supabase_flutter`, `provider`) đủ dùng.

### Files chính đã triển khai

- `src/lib/features/profile/data/models/profile_model.dart`: `Profile.fromJson`/`toJson`, nullable fields, `exam_date` dạng `YYYY-MM-DD`, `copyWith`.
- `src/lib/features/profile/data/repositories/profile_repository.dart`: `ProfileTable` seam để test, `SupabaseProfileTable` dùng `SupabaseClient`, `fetchProfile`, `loadOrCreateProfile`, `updateProfile`.
- `src/lib/features/profile/presentation/providers/profile_provider.dart`: state `profile/isLoading/isSaving/errorMessage`, `syncUid`, `refresh`, `updateProfile`, `clearError`.
- `src/lib/main.dart`: đăng ký `ProfileProvider` bằng `ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>`, sync theo `auth.uid`.
- `supabase/migrations/20261129_m1_07_profiles.sql`: tạo bảng, RLS, policy và trigger cập nhật `updated_at`.
- `src/test/features/profile/`: 12 unit tests cho model, repository và provider.

### Schema `public.profiles`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | `uuid primary key` | FK `auth.users(id) on delete cascade`; dùng chính Auth user ID. |
| `full_name` | `text null` | Chưa set mặc định. |
| `student_class` | `text null` | Chưa set mặc định. |
| `exam_date` | `date null` | Model map sang `DateTime` và serialize `YYYY-MM-DD`. |
| `current_level` | `text null` | Chưa set mặc định. |
| `daily_goal_minutes` | `integer not null default 30` | Repository chỉ insert `id`; DB cung cấp default. |
| `created_at` | `timestamptz not null default now()` | Do DB sinh. |
| `updated_at` | `timestamptz not null default now()` | Trigger `profiles_set_updated_at` cập nhật mỗi lần UPDATE. |

Không tạo trigger tự động tạo profile lúc signup. Profile được lazy-create khi `loadOrCreateProfile()` gọi `upsert(..., onConflict: 'id', ignoreDuplicates: true)`, nên không ghi đè dữ liệu cũ và không tạo row trùng.

### RLS

`alter table public.profiles enable row level security;` với 3 policy, tất cả giới hạn `to authenticated` và `auth.uid() = id`:

| Policy | Lệnh | Điều kiện |
|---|---|---|
| `profiles_select_own` | `SELECT` | `using (auth.uid() = id)` |
| `profiles_insert_own` | `INSERT` | `with check (auth.uid() = id)` |
| `profiles_update_own` | `UPDATE` | `using (auth.uid() = id) with check (auth.uid() = id)` |

Không có policy `DELETE`, không có policy dùng `service_role`, không grant truy cập chéo user, không đụng schema Auth hay module khác.

### Hành vi repository

- `fetchProfile()` đọc row của Auth user hiện tại; trả `null` nếu chưa có row.
- `loadOrCreateProfile()` trả row có sẵn nguyên vẹn; nếu chưa có thì insert `id`, đọc lại và trả profile mặc định.
- `updateProfile(Map)` chỉ gửi các key được phép (`fullName`, `studentClass`, `examDate`, `currentLevel`, `dailyGoalMinutes`) đã đổi sang tên cột DB; field không có trong map không bị đụng. `updated_at` do DB trigger cập nhật.
- Lỗi Supabase (`PostgrestException`/`StateError`) được ném lên `ProfileProvider` để hiển thị thông báo tiếng Việt theo convention hiện tại.

### Kiểm tra M1-07

| Kiểm tra | Kết quả |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!` — 79 tests (67 baseline + 12 tests M1-07). |
| Model serialize/deserialize | Pass: map đúng 8 cột; nullable và `exam_date` timestamp → date-only. |
| Repository load/create/update | Pass: lazy-create 1 lần, không ghi đè row cũ, update chỉ field yêu cầu, chặn field lạ/giá trị không hợp lệ. |
| Provider state/error | Pass: loading/data/syncUid(null)/refresh/update/validation error. |
| Migration trên project thật | **Applied** — local/remote history cùng `20261129`; chỉ migration M1-07 được push. |
| Schema trên project thật | **Verified** — cột/type/nullability, default `30`, timestamps, PK/FK đúng. |
| RLS policy trên project thật | **Verified** — RLS bật, 3 policy ownership, UPDATE có `USING` + `WITH CHECK`, không có DELETE policy. |
| Trigger `updated_at` | **Verified** — definition đúng + runtime rollback test ghi đè sentinel timestamp thành công; không data persisted. |
| Remote CRUD runtime | **Pending** — không có test account/fixture được chỉ định; không tự tạo/sửa profile user thật. |
| Reload/re-login persistence | **Pending** — chưa có E2E với test account. |
| RLS runtime ownership (2 user) | **Pending** — đã verify định nghĩa policy, chưa verify bằng JWT thật của 2 user khác nhau. |

### Verification còn thiếu (cần test account/fixture được chỉ định)

1. Đăng nhập bằng test account được chỉ định, dùng app/Repository thật để load → lazy-create → update profile; reload/re-authenticate và xác nhận dữ liệu vẫn còn trên remote.
2. Xác nhận `updated_at` tăng sau update thực tế từ app (không phải transaction rollback test).
3. Với 2 test user, dùng JWT thật của từng user để xác nhận user B không đọc/sửa được row của user A; không dùng service_role để giả lập.
4. Kiểm tra runtime app dùng publishable key/JWT phù hợp, không service_role key trong Flutter hay file tracked.

### Ngoài phạm vi M1-07

Không sửa Auth flow/router, Profile UI, Settings UI, M2–M5, không thêm dependency, không commit/push.

## 17. Danh sách task M1 (đề xuất, cập nhật theo thực tế)

| Task | Mục tiêu | Trạng thái | Phụ thuộc |
|---|---|---|---|
| M1-01 | Supabase SDK + client bootstrap + env config | **Done** | — |
| M1-02 | Auth state thật trên Supabase Auth; thay guest uid bằng `User?`, loading/error | **Done** | M1-01 |
| M1-03 | Register + Login email/password, route và form | **Done** | M1-02 |
| M1-04 | Session persistence + logout thật qua Supabase | **Done** — Session persistence và logout dùng implementation từ M1-02, đã kiểm thử thực tế thành công. | M1-02 |
| M1-05 | Google OAuth + cấu hình native redirect | **Done (code/UI)** — tích hợp Supabase OAuth, UI và Android redirect; chưa xác minh callback trên Android device | M1-01, M1-02 |
| M1-06 | Forgot password | **Done (code/UI)** — reset request, recovery callback, reset password và routing; chưa xác minh email link E2E trên Android | M1-03, M1-05 |
| M1-07 | Profile model + repository Supabase/Postgres | **Applied & schema/RLS/trigger verified** — chưa test CRUD/persistence E2E nên chưa fully completed. | M1-02 |
| M1-08 | Profile UI thay placeholder | Partial — placeholder, logout đã gọi Supabase | M1-07 |
| M1-09 | Settings: mục tiêu 30/45/60, giờ nhắc, sáng/tối | Not started | M1-02, M1-07 |
| M1-10 | Shared UI: dùng `LoadingView`/`ErrorView`, thêm button/card/dialog dùng chung | Partial | M1-02 |
| M1-11 | Security Rules/RLS + schema tối thiểu | Not started | Quyết định data model |
| M1-12 | Unit/widget test cho auth, redirect, logout, settings | Partial — có bootstrap/provider/redirect/login/register/Google UI, OAuth pending/timeout, forgot/reset validation và recovery routing; session persistence/logout đã xác minh thực tế tại M1-04; chưa có settings | M1-02 trở đi |

## 18. Nguyên tắc khi triển khai tiếp

- Giữ `provider`, `GoRouter`, `AppRoutes`, `HomeShell`, `AppTheme` hiện tại; chỉ mở rộng.
- Mọi truy cập Supabase đi qua `Supabase.instance.client` sau `SupabaseBootstrap.init()`.
- Không khôi phục Firebase dưới bất kỳ hình thức nào (dependency, bootstrap, config, collection name).
- Không gán schema bảng/Storage trong M1-01; chờ task data model riêng.
- Trước khi merge: `flutter analyze`, `flutter test`, kiểm tra `git diff` không chứa publishable key/service role key.

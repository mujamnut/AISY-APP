# 📚 Sawah App - Panduan Migrasi ke Clean Architecture

> **Nota Penting**: Projek ini telah disusun semula mengikut **Clean Architecture** pattern untuk meningkatkan maintainability, scalability, dan testability.

## 🎯 Apa Yang Telah Dibuat?

### ✅ 1. Struktur Folder Baru (Clean Architecture)

```
lib/
├── core/                          # 🆕 Shared utilities & configurations
│   ├── config/
│   │   └── env_config.dart       # Environment variables manager
│   ├── constants/
│   │   └── app_constants.dart    # Application constants
│   ├── theme/
│   │   └── app_theme.dart        # Material theme configuration
│   ├── utils/
│   │   ├── logger.dart           # Logging utility
│   │   └── validators.dart       # Form validators
│   ├── errors/
│   │   ├── exceptions.dart       # Custom exceptions
│   │   └── failures.dart         # Failure types
│   └── widgets/                  # Shared widgets (to be added)
│
├── domain/                        # 🆕 Business logic layer
│   ├── entities/                 # Pure business objects
│   │   ├── user_entity.dart
│   │   ├── land_entity.dart
│   │   ├── task_entity.dart
│   │   └── notification_entity.dart
│   ├── repositories/             # Abstract contracts (to be added)
│   └── usecases/                 # Business use cases (to be added)
│
├── data/                          # 🆕 Data layer
│   ├── models/                   # Data models with DB mapping
│   │   ├── user_model.dart
│   │   ├── land_model.dart
│   │   ├── task_model.dart
│   │   └── notification_model.dart
│   ├── datasources/              # External data sources
│   │   └── supabase_datasource.dart
│   └── repositories/             # Repository implementations (to be added)
│
├── presentation/                  # 🆕 UI layer (akan dipindahkan dari features/)
│   ├── admin/
│   ├── client/
│   ├── staff/
│   └── shared/
│       ├── widgets/
│       └── providers/
│
├── features/                      # ⚠️ LAMA - akan dimigrate ke presentation/
│   ├── admin/
│   ├── client/
│   └── staff/
│
├── models/                        # ⚠️ LAMA - akan diganti dengan data/models & domain/entities
├── services/                      # ⚠️ LAMA - akan diganti dengan data/datasources
├── config/                        # ⚠️ LAMA - akan diganti dengan core/config
├── routes/                        # ⚠️ Akan diupgrade dengan go_router
├── screens/                       # ⚠️ LAMA - akan dimigrate ke presentation/
└── main.dart                      # ⚠️ Akan diupdate
```

---

## 🔧 Dependencies Baru Yang Ditambah

```yaml
# State Management
flutter_riverpod: ^2.6.1         # Modern state management

# Navigation
go_router: ^14.6.2                # Declarative routing

# Environment Variables
flutter_dotenv: ^5.2.1            # Secure config management

# Utilities
equatable: ^2.0.7                 # Value equality
dartz: ^0.10.1                    # Functional programming (Either type)
```

---

## 🔐 Keselamatan: Environment Variables

### Sebelum (❌ Tidak selamat):
```dart
// lib/config/supabase_config.dart
class SupabaseConfig {
  static const String url = 'https://zlfpfwnqmmwwjyfyymju.supabase.co';
  static const String anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
}
```

### Sekarang (✅ Selamat):
```dart
// .env file (NOT committed to Git)
SUPABASE_URL=https://zlfpfwnqmmwwjyfyymju.supabase.co
SUPABASE_ANON_KEY=your_key_here

// lib/core/config/env_config.dart
class EnvConfig {
  static String get supabaseUrl => dotenv.env['SUPABASE_URL']!;
  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY']!;
}
```

**📝 Nota**: File `.env` telah ditambah ke `.gitignore`. Gunakan `.env.example` sebagai template.

---

## 🏗️ Clean Architecture Layers

### 1️⃣ **Domain Layer** (lib/domain/)
**Tujuan**: Business logic yang independent dari teknologi

**Contoh Entity**:
```dart
// domain/entities/user_entity.dart
class UserEntity extends Equatable {
  final String id;
  final String name;
  final String email;
  final String role;

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'staff';
  bool get isClient => role == 'client';
}
```

**Kelebihan**:
- Pure Dart (no Flutter dependencies)
- Business rules in one place
- Easy to test
- Reusable across platforms

---

### 2️⃣ **Data Layer** (lib/data/)
**Tujuan**: Handle data fetching & caching

**Contoh Model**:
```dart
// data/models/user_model.dart
class UserModel extends UserEntity {
  // Extends entity, adds DB serialization

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      email: map['email'],
      role: map['role'],
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
  };
}
```

**Data Source**:
```dart
// data/datasources/supabase_datasource.dart
class SupabaseDatasource {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
    );
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    // Implementation with error handling
  }
}
```

---

### 3️⃣ **Presentation Layer** (lib/presentation/)
**Tujuan**: UI & user interaction

**Struktur yang dicadangkan**:
```
presentation/
├── admin/
│   ├── home/
│   │   ├── home_screen.dart
│   │   ├── home_provider.dart
│   │   └── widgets/
│   ├── fields/
│   └── users/
├── client/
│   ├── home/
│   ├── gallery/
│   └── history/
├── staff/
│   ├── home/
│   ├── tasks/
│   └── map/
└── shared/
    ├── widgets/
    │   ├── custom_button.dart
    │   ├── custom_text_field.dart
    │   └── loading_indicator.dart
    └── providers/
```

---

## 🎨 Theme System Baru

Sebelum, theme di-define inline dalam `main.dart`. Sekarang centralized:

```dart
// core/theme/app_theme.dart
class AppTheme {
  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
    // ... lengkap dengan card, button, input themes
  );
}

// Penggunaan dalam main.dart
MaterialApp(
  theme: AppTheme.lightTheme,
  // ...
);
```

---

## 📊 Error Handling Yang Konsisten

### Custom Exceptions
```dart
// core/errors/exceptions.dart
class AuthException extends AppException {
  const AuthException({required String message});
}

class ServerException extends AppException {
  const ServerException({required String message});
}
```

### Failures (untuk UI)
```dart
// core/errors/failures.dart
abstract class Failure {
  final String message;
}

class AuthFailure extends Failure {
  AuthFailure({required String message}) : super(message: message);
}
```

### Penggunaan dengan Either (Functional)
```dart
// Akan ditambah dalam repositories
Future<Either<Failure, User>> login(String email, String password) async {
  try {
    final user = await datasource.signIn(email, password);
    return Right(user);
  } on AuthException catch (e) {
    return Left(AuthFailure(message: e.message));
  }
}
```

---

## 🧪 Validators Utility

Sebelum ini, validation code scattered. Sekarang centralized:

```dart
// core/utils/validators.dart
class Validators {
  static String? email(String? value) {
    if (value == null || value.isEmpty) return 'Email diperlukan';
    if (!emailRegex.hasMatch(value)) return 'Email tidak sah';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Kata laluan diperlukan';
    if (value.length < 6) return 'Minimum 6 aksara';
    return null;
  }
}

// Penggunaan dalam form
TextFormField(
  validator: Validators.email,
  // ...
)
```

---

## 📝 Logger Utility

Sebelum menggunakan `print()` everywhere. Sekarang:

```dart
// core/utils/logger.dart
class Logger {
  static void info(String message) => print('[INFO] $message');
  static void error(String message, [Object? error]) => print('[ERROR] $message: $error');
  static void success(String message) => print('[SUCCESS] $message');
}

// Penggunaan
Logger.info('User logged in successfully');
Logger.error('Failed to fetch data', exception);
```

---

## 🚀 Langkah Seterusnya (BELUM SIAP)

Untuk melengkapkan migration, berikut adalah yang perlu dibuat:

### 1. **Repositories** (Pattern antara domain & data)
```dart
// domain/repositories/user_repository.dart (Abstract)
abstract class UserRepository {
  Future<Either<Failure, UserEntity>> login(String email, String password);
  Future<Either<Failure, void>> logout();
  Future<Either<Failure, UserEntity>> getCurrentUser();
}

// data/repositories/user_repository_impl.dart (Implementation)
class UserRepositoryImpl implements UserRepository {
  final SupabaseDatasource datasource;

  @override
  Future<Either<Failure, UserEntity>> login(String email, String password) async {
    // Implementation
  }
}
```

### 2. **Riverpod Providers**
```dart
// presentation/shared/providers/auth_provider.dart
final authRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(datasource: SupabaseDatasource());
});

final currentUserProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserEntity?>>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});
```

### 3. **Go Router Configuration**
```dart
// core/config/router_config.dart
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(currentUserProvider);

  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminHomeScreen(),
      ),
      // ...
    ],
    redirect: (context, state) {
      // Role-based redirects
    },
  );
});
```

### 4. **Migrate Existing Screens**
Pindahkan semua screens dari `features/` ke `presentation/`:
- Break down large files (1300+ lines) into smaller widgets
- Use Riverpod for state management
- Implement proper error handling

### 5. **Shared Widgets Library**
```dart
// presentation/shared/widgets/custom_button.dart
class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  // Reusable button component
}
```

### 6. **Update main.dart**
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await EnvConfig.load();

  // Initialize Supabase
  await SupabaseDatasource.initialize();

  runApp(
    ProviderScope(
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: EnvConfig.appName,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
```

---

## ⚠️ Breaking Changes

Jika anda ingin menggunakan struktur baru sekarang:

### Import Paths Berubah:

**Sebelum**:
```dart
import 'package:sawah_app/models/user.dart';
import 'package:sawah_app/services/supabase_service.dart';
import 'package:sawah_app/config/supabase_config.dart';
```

**Sekarang**:
```dart
import 'package:sawah_app/domain/entities/user_entity.dart';
import 'package:sawah_app/data/models/user_model.dart';
import 'package:sawah_app/data/datasources/supabase_datasource.dart';
import 'package:sawah_app/core/config/env_config.dart';
```

---

## 📦 File Structure Comparison

### Sebelum:
```
lib/
├── main.dart (229 lines)
├── config/supabase_config.dart (credentials exposed!)
├── models/ (11 files, mixed concerns)
├── services/ (2 files, tightly coupled)
├── features/ (56 files, inconsistent structure)
├── screens/ (login_screen.dart 25,761 lines! 😱)
└── routes/ (incomplete)
```

### Sekarang:
```
lib/
├── main.dart (to be updated)
├── core/ (utilities, config, theme, errors)
│   ├── config/env_config.dart (secure!)
│   ├── constants/app_constants.dart
│   ├── theme/app_theme.dart
│   ├── utils/ (logger, validators)
│   └── errors/ (exceptions, failures)
├── domain/ (business logic)
│   └── entities/ (4 entities created)
├── data/ (data access)
│   ├── models/ (4 models with mappers)
│   └── datasources/supabase_datasource.dart
├── presentation/ (UI - to be migrated)
└── features/ (legacy - to be removed)
```

---

## 🎯 Kelebihan Struktur Baru

### 1. **Separation of Concerns**
- Business logic (domain) separated from UI (presentation)
- Data access isolated in data layer
- Easy to swap implementations

### 2. **Testability**
```dart
// Easy to test domain entities
test('User should be admin', () {
  final user = UserEntity(id: '1', name: 'Admin', email: 'a@a.com', role: 'admin');
  expect(user.isAdmin, true);
});

// Easy to mock repositories
final mockRepo = MockUserRepository();
when(mockRepo.login(any, any)).thenAnswer((_) async => Right(mockUser));
```

### 3. **Scalability**
- Add features without touching existing code
- Multiple developers can work simultaneously
- Clear boundaries between modules

### 4. **Maintainability**
- Find code easily
- Understand dependencies
- Refactor with confidence

### 5. **Security**
- Credentials in .env (not committed)
- Environment-based configuration
- Consistent error handling

---

## 📚 Best Practices Yang Digunakan

1. ✅ **SOLID Principles**
   - Single Responsibility
   - Open/Closed
   - Dependency Inversion

2. ✅ **Design Patterns**
   - Repository Pattern
   - Provider Pattern (Riverpod)
   - Factory Pattern (Model constructors)

3. ✅ **Code Quality**
   - Const constructors where possible
   - Named parameters for clarity
   - Documentation comments
   - Equatable for value comparison

4. ✅ **Security**
   - Environment variables
   - .gitignore for secrets
   - Input validation

---

## 🔄 Migration Checklist

- [x] Setup folder structure
- [x] Add new dependencies
- [x] Create .env file & gitignore
- [x] Create core utilities (theme, constants, validators, logger)
- [x] Create error handling (exceptions, failures)
- [x] Create domain entities (User, Land, Task, Notification)
- [x] Create data models with mappers
- [x] Create Supabase datasource
- [ ] Create repository interfaces (domain/repositories)
- [ ] Create repository implementations (data/repositories)
- [ ] Setup Riverpod providers
- [ ] Configure go_router
- [ ] Create shared widgets
- [ ] Migrate admin screens
- [ ] Migrate client screens
- [ ] Migrate staff screens
- [ ] Update main.dart
- [ ] Remove old folders (features, models, services, config)
- [ ] Add unit tests
- [ ] Add widget tests
- [ ] Update README.md

---

## 🆘 Sokongan & Soalan

Jika anda ada masalah atau soalan:

1. Baca dokumentasi ini dengan teliti
2. Check file examples yang sudah dibuat:
   - `lib/domain/entities/user_entity.dart`
   - `lib/data/models/user_model.dart`
   - `lib/data/datasources/supabase_datasource.dart`
   - `lib/core/theme/app_theme.dart`
3. Follow the pattern untuk entities & models lain

---

## 📖 Rujukan & Learning Resources

- [Clean Architecture by Uncle Bob](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [Flutter Clean Architecture](https://resocoder.com/2019/08/27/flutter-tdd-clean-architecture-course-1-explanation-project-structure/)
- [Riverpod Documentation](https://riverpod.dev/)
- [Go Router Documentation](https://pub.dev/packages/go_router)

---

**🎉 Tahniah! Anda kini mempunyai asas yang kukuh untuk Clean Architecture!**

Projek ini sekarang lebih:
- 🔒 Selamat (environment variables)
- 🧪 Mudah di-test
- 📦 Mudah di-maintain
- 🚀 Scalable untuk growth
- 👥 Team-friendly

**Langkah seterusnya**: Complete the migration mengikut checklist di atas.

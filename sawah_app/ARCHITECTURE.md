# 🏛️ Sawah App - Clean Architecture

## 📐 Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                      │
│                         (lib/presentation/)                 │
│  ┌───────────┐  ┌───────────┐  ┌───────────┐              │
│  │   Admin   │  │  Client   │  │   Staff   │              │
│  │  Screens  │  │  Screens  │  │  Screens  │              │
│  └─────┬─────┘  └─────┬─────┘  └─────┬─────┘              │
│        │              │              │                      │
│        └──────────────┼──────────────┘                      │
│                       │                                      │
│              ┌────────▼────────┐                            │
│              │   Riverpod      │                            │
│              │   Providers     │                            │
│              └────────┬────────┘                            │
└───────────────────────┼──────────────────────────────────────┘
                        │
                        │ Calls
                        ▼
┌─────────────────────────────────────────────────────────────┐
│                      DOMAIN LAYER                           │
│                      (lib/domain/)                          │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                    Entities                         │   │
│  │  • UserEntity  • LandEntity  • TaskEntity          │   │
│  │  • NotificationEntity                              │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │             Repository Interfaces                   │   │
│  │  • UserRepository  • LandRepository                │   │
│  │  • TaskRepository  • NotificationRepository        │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                   Use Cases                         │   │
│  │  • LoginUseCase  • GetLandsUseCase                 │   │
│  │  • CreateTaskUseCase                               │   │
│  └─────────────────────────────────────────────────────┘   │
└───────────────────────┬──────────────────────────────────────┘
                        │
                        │ Implements
                        ▼
┌─────────────────────────────────────────────────────────────┐
│                       DATA LAYER                            │
│                       (lib/data/)                           │
│  ┌─────────────────────────────────────────────────────┐   │
│  │           Repository Implementations                │   │
│  │  • UserRepositoryImpl  • LandRepositoryImpl        │   │
│  │  • TaskRepositoryImpl                              │   │
│  └────────────┬────────────────────────────────────────┘   │
│               │                                              │
│               │ Uses                                         │
│               ▼                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                  Data Models                        │   │
│  │  • UserModel  • LandModel  • TaskModel             │   │
│  │  (with toEntity() & fromMap())                     │   │
│  └────────────┬────────────────────────────────────────┘   │
│               │                                              │
│               │ Maps                                         │
│               ▼                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                  Data Sources                       │   │
│  │         • SupabaseDatasource                       │   │
│  │         • LocalDatasource (future)                 │   │
│  └────────────┬────────────────────────────────────────┘   │
└────────────────┼──────────────────────────────────────────────┘
                 │
                 │ Fetches from
                 ▼
┌─────────────────────────────────────────────────────────────┐
│                   EXTERNAL SERVICES                         │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   Supabase   │  │  Local DB    │  │  APIs        │     │
│  │  (PostgreSQL)│  │  (Hive/SQFlite)│  (future)    │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                      CORE LAYER                             │
│                      (lib/core/)                            │
│  • Config  • Constants  • Theme  • Utilities  • Errors     │
│  (Used by all layers)                                       │
└─────────────────────────────────────────────────────────────┘
```

---

## 🔄 Data Flow

### 1. User Login Flow

```
┌─────────────┐
│ LoginScreen │ (Presentation)
└──────┬──────┘
       │
       │ 1. User taps login
       ▼
┌─────────────────┐
│ AuthProvider    │ (Riverpod)
└──────┬──────────┘
       │
       │ 2. Calls repository
       ▼
┌──────────────────┐
│ UserRepository   │ (Domain - Interface)
└──────┬───────────┘
       │
       │ 3. Implementation
       ▼
┌──────────────────────┐
│ UserRepositoryImpl   │ (Data)
└──────┬───────────────┘
       │
       │ 4. Fetches from datasource
       ▼
┌────────────────────────┐
│ SupabaseDatasource     │ (Data)
└──────┬─────────────────┘
       │
       │ 5. API call
       ▼
┌──────────────────┐
│    Supabase      │ (External)
└──────┬───────────┘
       │
       │ 6. Returns AuthResponse
       ▼
┌────────────────────────┐
│ SupabaseDatasource     │
│ Maps to UserModel      │
└──────┬─────────────────┘
       │
       │ 7. Converts to entity
       ▼
┌──────────────────────┐
│ UserRepositoryImpl   │
│ Returns UserEntity   │
└──────┬───────────────┘
       │
       │ 8. Updates state
       ▼
┌─────────────────┐
│ AuthProvider    │
│ State updated   │
└──────┬──────────┘
       │
       │ 9. UI rebuilds
       ▼
┌─────────────┐
│ Home Screen │ (Presentation)
└─────────────┘
```

---

## 📦 Dependency Rules

```
┌────────────────────────────────────────────────┐
│            DEPENDENCY DIRECTION                │
│                                                │
│   Presentation  ──────▶  Domain                │
│                                                │
│   Data  ────────────────▶  Domain              │
│                                                │
│   Everyone  ─────────────▶  Core               │
│                                                │
│   Domain  ──────────────X  Data (NEVER!)      │
│   Domain  ──────────────X  Presentation        │
│                                                │
└────────────────────────────────────────────────┘
```

**Rules**:
- ✅ Presentation can depend on Domain
- ✅ Data can depend on Domain
- ✅ All layers can depend on Core
- ❌ Domain CANNOT depend on Data or Presentation
- ❌ Data CANNOT depend on Presentation

---

## 🗂️ File Organization

### Example: User Feature

```
lib/
├── domain/
│   ├── entities/
│   │   └── user_entity.dart           # Pure business object
│   ├── repositories/
│   │   └── user_repository.dart       # Abstract interface
│   └── usecases/
│       ├── login_usecase.dart         # Business logic
│       ├── logout_usecase.dart
│       └── get_current_user_usecase.dart
│
├── data/
│   ├── models/
│   │   └── user_model.dart            # Extends UserEntity + DB mapping
│   ├── datasources/
│   │   ├── user_remote_datasource.dart # Supabase calls
│   │   └── user_local_datasource.dart  # Local cache
│   └── repositories/
│       └── user_repository_impl.dart   # Implements interface
│
└── presentation/
    ├── admin/
    │   └── users/
    │       ├── screens/
    │       │   └── user_management_screen.dart
    │       ├── widgets/
    │       │   ├── user_card.dart
    │       │   └── user_form.dart
    │       └── providers/
    │           └── users_provider.dart
    ├── client/
    │   └── profile/
    │       ├── screens/
    │       │   └── profile_screen.dart
    │       └── providers/
    │           └── profile_provider.dart
    └── shared/
        ├── widgets/
        │   └── user_avatar.dart
        └── providers/
            └── auth_provider.dart
```

---

## 🎯 Layer Responsibilities

### 🎨 **Presentation Layer**
**Purpose**: UI & user interaction
**Contains**:
- Screens/Pages
- Widgets
- Riverpod Providers (state management)
- Navigation logic

**Rules**:
- Can only call Domain layer (through repositories/usecases)
- Contains zero business logic
- Handles only UI state
- Reacts to user input

**Example**:
```dart
class LoginScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: authState.when(
        data: (user) => HomeScreen(),
        loading: () => CircularProgressIndicator(),
        error: (e, s) => ErrorWidget(error: e),
      ),
    );
  }
}
```

---

### 💼 **Domain Layer**
**Purpose**: Business logic (pure Dart, no Flutter!)
**Contains**:
- Entities (business objects)
- Repository interfaces
- Use cases (business operations)

**Rules**:
- ZERO dependencies on other layers
- Platform independent (can work on web, mobile, backend)
- Contains all business rules
- Defines contracts (interfaces)

**Example Entity**:
```dart
class UserEntity extends Equatable {
  final String id;
  final String role;

  bool get isAdmin => role == 'admin';
  bool canAccessAdminPanel() => isAdmin;
  bool canEditLand(String landOwnerId) => isAdmin || id == landOwnerId;
}
```

**Example Repository Interface**:
```dart
abstract class UserRepository {
  Future<Either<Failure, UserEntity>> login(String email, String password);
  Future<Either<Failure, List<UserEntity>>> getAllUsers();
  Future<Either<Failure, void>> updateUser(UserEntity user);
}
```

**Example Use Case**:
```dart
class LoginUseCase {
  final UserRepository repository;

  Future<Either<Failure, UserEntity>> call(String email, String password) async {
    // Validate input
    if (email.isEmpty || password.isEmpty) {
      return Left(ValidationFailure(message: 'Email & password required'));
    }

    // Call repository
    return await repository.login(email, password);
  }
}
```

---

### 💾 **Data Layer**
**Purpose**: Data fetching & persistence
**Contains**:
- Models (with serialization)
- Repository implementations
- Data sources (remote/local)

**Rules**:
- Implements Domain repository interfaces
- Handles data conversion (Model ↔ Entity)
- Manages caching strategy
- Handles API/database errors

**Example Model**:
```dart
class UserModel extends UserEntity {
  // Inherits all entity properties + methods

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      role: map['role'],
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'role': role,
  };

  UserEntity toEntity() => UserEntity(
    id: id,
    name: name,
    role: role,
  );
}
```

**Example Repository Implementation**:
```dart
class UserRepositoryImpl implements UserRepository {
  final SupabaseDatasource remoteDatasource;
  final UserLocalDatasource? localDatasource;

  @override
  Future<Either<Failure, UserEntity>> login(String email, String password) async {
    try {
      // 1. Call remote datasource
      final response = await remoteDatasource.signIn(email, password);

      // 2. Convert to model
      final userModel = UserModel.fromMap(response.user!.toJson());

      // 3. Cache locally (optional)
      await localDatasource?.cacheUser(userModel);

      // 4. Return entity
      return Right(userModel.toEntity());

    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    }
  }
}
```

---

### 🔧 **Core Layer**
**Purpose**: Shared utilities used by all layers
**Contains**:
- Configuration (env, app config)
- Constants
- Theme
- Utilities (logger, validators)
- Error handling
- Shared widgets

**Rules**:
- No business logic
- Can be used by any layer
- Should be generic & reusable

**Examples**:
```dart
// Config
class EnvConfig {
  static String get supabaseUrl => dotenv.env['SUPABASE_URL']!;
}

// Constants
class AppConstants {
  static const String usersTable = 'users';
  static const String roleAdmin = 'admin';
}

// Utils
class Logger {
  static void error(String msg, [Object? e]) => print('[ERROR] $msg: $e');
}

// Validators
class Validators {
  static String? email(String? value) {
    if (!emailRegex.hasMatch(value ?? '')) return 'Invalid email';
    return null;
  }
}
```

---

## 🔀 Error Handling Strategy

```
┌──────────────────┐
│  Data Source     │
│  throws          │
│  Exception       │ ──┐
└──────────────────┘   │
                       │
                       │ Catch
                       ▼
┌──────────────────┐
│  Repository      │
│  converts to     │
│  Either<Failure, │ ──┐
│  Success>        │   │
└──────────────────┘   │
                       │ Returns
                       ▼
┌──────────────────┐
│  Provider        │
│  handles         │
│  AsyncValue      │ ──┐
└──────────────────┘   │
                       │ Updates
                       ▼
┌──────────────────┐
│  UI              │
│  shows error     │
│  message         │
└──────────────────┘
```

**Flow**:
1. **Datasource** throws specific exception (AuthException, NetworkException)
2. **Repository** catches exception, converts to Failure, returns Either
3. **Provider** updates AsyncValue state (loading/data/error)
4. **UI** reacts to state changes, shows appropriate message

---

## 🧪 Testing Strategy

```
┌─────────────────────────────────────────────┐
│              Testing Pyramid                │
│                                             │
│                   ▲                         │
│                  ╱ ╲                        │
│                 ╱ UI ╲                      │
│                ╱ Tests╲  (Widget Tests)    │
│               ╱─────────╲                   │
│              ╱Integration╲                  │
│             ╱    Tests    ╲                 │
│            ╱───────────────╲                │
│           ╱                 ╲               │
│          ╱   Unit Tests     ╲              │
│         ╱  (Domain, Repo)    ╲             │
│        ╱─────────────────────╲            │
│                                             │
└─────────────────────────────────────────────┘
```

### Unit Tests (Most Important)
```dart
// Test entities
test('User should be admin when role is admin', () {
  final user = UserEntity(id: '1', name: 'Test', email: 'test@test.com', role: 'admin');
  expect(user.isAdmin, true);
});

// Test use cases
test('LoginUseCase should return failure when email is empty', () async {
  final usecase = LoginUseCase(repository: mockRepo);
  final result = await usecase('', 'password');
  expect(result.isLeft(), true);
});

// Test repositories
test('UserRepository should return user on successful login', () async {
  when(mockDatasource.signIn(any, any)).thenAnswer((_) async => mockAuthResponse);
  final result = await repository.login('test@test.com', 'password');
  expect(result.isRight(), true);
});
```

### Widget Tests
```dart
testWidgets('LoginScreen should show error on invalid email', (tester) async {
  await tester.pumpWidget(MyApp());
  await tester.enterText(find.byType(EmailField), 'invalid');
  await tester.tap(find.text('Login'));
  await tester.pump();
  expect(find.text('Invalid email'), findsOneWidget);
});
```

---

## 📊 Benefits of This Architecture

| Benefit | Description |
|---------|-------------|
| **Testability** | Each layer can be tested independently with mocks |
| **Maintainability** | Clear separation makes code easy to find & update |
| **Scalability** | Add features without affecting existing code |
| **Flexibility** | Swap implementations (e.g., change from Supabase to Firebase) |
| **Reusability** | Domain entities can be used across multiple features |
| **Team Collaboration** | Multiple developers can work on different layers |
| **Platform Independence** | Business logic works on any platform (mobile, web, desktop) |

---

## 🎓 Learning Resources

- [Clean Architecture (Uncle Bob)](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [Reso Coder - Flutter Clean Architecture](https://resocoder.com/flutter-clean-architecture-tdd/)
- [Riverpod Documentation](https://riverpod.dev/)
- [Effective Dart](https://dart.dev/guides/language/effective-dart)

---

**Status**: ✅ Architecture Implemented
**Next**: Migrate features to new structure

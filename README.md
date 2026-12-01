# EbookConnect – Week 14 Static UI

Four Flutter screens based on the supplied FlutterFlow designs:
- Splash screen
- Welcome screen
- Login screen
- Create account screen

## Widget tree sketches

### Splash screen

```text
Scaffold
└── SafeArea
    └── Align
        └── Column
            ├── BrandLogo
            │   └── ClipOval
            │       └── Image.asset (logo.png)
            ├── SizedBox
            ├── BrandName (RichText)
            └── Text (tagline)
```

### Welcome screen

```text
Scaffold
└── SafeArea
    └── SingleChildScrollView
        └── Column
            ├── SizedBox
            ├── SizedBox
            │   └── Stack
            │       ├── Image.asset (people at the back.png)
            │       ├── Positioned
            │       │   └── Container (heart icon)
            │       └── Positioned
            │           └── Container (image icon)
            ├── Text (welcome title)
            ├── Padding
            │   └── Text (introductory message)
            ├── Padding
            │   └── PrimaryActionButton
            ├── OrDivider
            ├── Padding
            │   └── Column
            │       ├── SocialButton (Google)
            │       ├── SocialButton (GitHub)
            │       └── SocialButton (Facebook)
            └── Row (account prompt and Login link)
```

### Login screen

```text
Scaffold
└── SafeArea
    └── SingleChildScrollView
        └── Form
            └── Column
                ├── BrandLogo
                ├── BrandName
                ├── Text (title and description)
                ├── FieldLabel (Email)
                ├── AppFormField
                │   └── TextFormField (email)
                ├── FieldLabel (Password)
                ├── AppFormField
                │   └── TextFormField (password and visibility toggle)
                ├── Row (remember-me Checkbox and Forgot Password button)
                ├── PrimaryActionButton
                ├── OrDivider
                ├── Row (social sign-in IconButtons)
                └── Row (account prompt and Register link)
```

### Create account screen

```text
Scaffold
└── SafeArea
    └── SingleChildScrollView
        └── Form
            └── Column
                ├── BrandLogo
                ├── BrandName
                ├── Text (title and description)
                ├── FieldLabel (Username)
                ├── AppFormField
                │   └── TextFormField (username)
                ├── FieldLabel (Email)
                ├── AppFormField
                │   └── TextFormField (email)
                ├── FieldLabel (Password)
                ├── AppFormField
                │   └── TextFormField (password and visibility toggle)
                ├── FieldLabel (Confirm password)
                ├── AppFormField
                │   └── TextFormField (confirmation and visibility toggle)
                ├── Text.rich (terms and privacy text)
                ├── PrimaryActionButton
                └── Row (account prompt and Login link)
```

## Setup
1. Create a Flutter project, or copy these files into an existing Flutter project.
2. Keep the supplied `assets/images/` folder.
3. Register the asset folder in `pubspec.yaml`.
4. Run `flutter pub get`.
5. Run `flutter run`.

## Preview screens
Open `lib/main.dart` and change `previewScreen` to `PreviewScreen.splash`,
`PreviewScreen.welcome`, `PreviewScreen.login`, or `PreviewScreen.register`.

The welcome, login, and register links navigate between screens. Authentication,
password recovery, and account creation show a message because no backend is configured.
Login and registration fields accept input and validate required values, email format,
and matching passwords. The remember-me checkbox and password visibility controls work.

## EPUB library
Readers can import EPUB files from the bookshelf. The reader follows the EPUB
spine order, displays manifest-linked cover images, and stores imported book
content, bookmarks, and reading progress locally on the device. This local
library is not synced to an account or backend.

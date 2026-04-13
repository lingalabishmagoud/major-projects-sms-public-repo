# Student Management System

## About Our Project

> **Empowering institutions, connecting educators, and inspiring students through a unified and seamless educational platform.**

The Student Management System is a comprehensive platform built to streamline the daily operations of educational institutions. It features dedicated applications for administrators, teachers, and students, all operating from a single, centralized backend to ensure real-time data synchronization and efficiency.

📱 **Fully Cross-Platform Support**: The system is fully developed and used as native **Android Apps**, alongside responsive Web applications, giving administrators, faculty, and students the flexibility to access their portals optimally across their smartphones and desktop browsers.

## 🛠 Tech Stack

- **Frontend & Mobile Framework**: [Flutter](https://flutter.dev/) & Dart (Cross-platform for Android and Web)
- **Backend & Database**: [Appwrite](https://appwrite.io/) (Authentication, Databases, and Storage)
- **Web Deployment**: [Firebase Hosting](https://firebase.google.com/docs/hosting)
- **Architecture**: Monorepo structure with shared core packages for scalable development

---

## Live Web Apps

You can access the apps live on the internet:

- **Admin App**: [https://sms-admin-app.web.app](https://sms-admin-app.web.app) *(or https://sms-admin-app.web.app/admin/)*
- **Student App**: [https://sms-student-app.web.app](https://sms-student-app.web.app) *(or https://sms-admin-app.web.app/student/)*
- **Teacher App**: [https://sms-teacher-app.web.app](https://sms-teacher-app.web.app) *(or https://sms-admin-app.web.app/teacher/)*

## Default Credentials

### Roles
- **Admin**: admin@sms.com / Admin@1234
- **Teacher**: teacher@sms.com / Teacher@1234
- **Student**: student@sms.com / Student@1234

### Sample Teacher Accounts
| Name | Email | Password |
|---|---|---|
| Teacher 1 | teacher1@sms.com | password123 |
| Teacher 2 | teacher2@sms.com | password123 |
| Teacher 3 | teacher3@sms.com | password123 |
| Teacher 4 | teacher4@sms.com | password123 |
| Teacher 5 | teacher5@sms.com | password123 |

### Sample Student Accounts
| Name | Email | Password |
|---|---|---|
| Student 1 | student1@sms.com | password123 |
| Student 2 | student2@sms.com | password123 |
| Student 3 | student3@sms.com | password123 |
| Student 4 | student4@sms.com | password123 |
| Student 5 | student5@sms.com | password123 |

---

## Appwrite Backend Configuration

### 📱 For the Android Emulator Apps
Even though the app is built in Flutter, you are currently running the Android version on the emulator. In Appwrite, you should register it specifically as an Android app.

1. Click the **+ Add platform** button in Appwrite.
2. Select **Android** from the dropdown menu.
3. **Name**: Type any descriptive name (e.g., "Admin Android", "Student Android").
4. **Package Name**: This is the most important part! Copy and paste these exactly:
   - **Admin App**: `com.biharsh.admin`
   - **Student App**: `com.biharsh.student`
   - **Teacher App**: `com.biharsh.teacher`
5. Click **Next / Register** to save it. You do not need to follow the proceeding steps it gives you for adding SDK code (the existing Flutter code handles this).
6. Repeat this process 3 times, once for each package name.

### 🌐 For the Web Apps
If you run the app on your local computer browser (`localhost`), it should actually already bypass the buffering error because `localhost` is registered as a Web platform.

However, if you want to deploy to Firebase and have it work on the live internet:
1. Click the **+ Add platform** button again.
2. Select **</> Web** from the dropdown menu.
3. **Name**: Give it a title (e.g., "Admin Live Site").
4. **Hostname**: Put your actual Firebase Hosting URL without the `https://` or `www` part.
5. Click **Next / Register**.
6. Repeat for your distinct Firebase URLs if each app has a different web address:
   - **Admin App**: `sms-admin-app.web.app`
   - **Student App**: `sms-student-app.web.app`
   - **Teacher App**: `sms-teacher-app.web.app`

---

## Android App Deployment

### Method 1: Sharing the APK Directly (Ready for you now) 🟢
These are the files currently being generated. They are fully optimized, release-mode apps, perfect for sending to people. Your users will just need to tap the file to install it.
- **Admin App**: `e:\projects\andriod app develpment\app\student_management_system\apps\admin\build\app\outputs\flutter-apk\app-release.apk`
- **Student App**: `e:\projects\andriod app develpment\app\student_management_system\apps\student\build\app\outputs\flutter-apk\app-release.apk`
- **Teacher App**: `e:\projects\andriod app develpment\app\student_management_system\apps\teacher\build\app\outputs\flutter-apk\app-release.apk`

### Method 2: Creating Cryptographically Signed Apps for Google Play Store 🔵
If you want to upload any of these apps to the Google Play Store or if you want Android to treat them as official app updates down the road, you must sign them with a personal Keystore file. Here are the 4 steps involved for each app:

1. **Generate a Keystore file (.jks)**
   Run a command like this in your terminal to create a completely unique encryption file (your keystore):
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   *You will be asked to create a password for it. Keep this file and password extremely safe; if you lose it, you can never update your app on the Play Store again.*

2. **Create a `key.properties` file**
   In the `android` folder of your app, you create a file named `key.properties` and add your passwords/paths:
   ```properties
   storePassword=your_password
   keyPassword=your_password
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```

3. **Tell Flutter to use it (`build.gradle`)**
   You edit your `android/app/build.gradle` file to read those passwords and apply them to the release build.

4. **Build the Android App Bundle (AAB)**
   Instead of an `.apk`, Google Play prefers An App Bundle (`.aab`) which optimizes downloads for individual devices:
   ```bash
   flutter build appbundle
   ```

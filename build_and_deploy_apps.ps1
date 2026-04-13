$ErrorActionPreference = "Stop"

Write-Host "Building Student App..."
cd "e:\projects\andriod app develpment\app\student_management_system\apps\student"
flutter build web --base-href="/student/" --release

Write-Host "Copying Student App..."
New-Item -ItemType Directory -Force -Path "..\..\public_web\student"
Copy-Item -Path "build\web\*" -Destination "..\..\public_web\student" -Recurse -Force

Write-Host "Building Teacher App..."
cd "e:\projects\andriod app develpment\app\student_management_system\apps\teacher"
flutter build web --base-href="/teacher/" --release

Write-Host "Copying Teacher App..."
New-Item -ItemType Directory -Force -Path "..\..\public_web\teacher"
Copy-Item -Path "build\web\*" -Destination "..\..\public_web\teacher" -Recurse -Force

Write-Host "Deploying to Firebase..."
cd "e:\projects\andriod app develpment\app\student_management_system"
firebase deploy --only hosting

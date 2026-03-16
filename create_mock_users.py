import urllib.request
import json

endpoint = "https://fra.cloud.appwrite.io/v1"
project_id = "69af2aab002f350ca4b1"
api_key = "standard_1b5f1f5879780a27ec3644e5daf34466fa9a94c632465ca7d64c8f279bf9242997b507d32b8c555b9756b68ca56a67c7589c44fa55896633cc0ae5e76a6728a93dcc53a0c08fe945dc589e086416046585753b526bb07346a47f633111692114d177efcfb91e2b942c83eb9360167dda17ff059fbad8565fa619a8dba1f01cf3"
database_id = "sms_main_db"

def api_call(path, method, data=None):
    url = f"{endpoint}{path}"
    headers = {
        "X-Appwrite-Project": project_id,
        "X-Appwrite-Key": api_key,
        "Content-Type": "application/json"
    }
    
    req = urllib.request.Request(url, headers=headers, method=method)
    if data:
        req.data = json.dumps(data).encode('utf-8')
    
    try:
        with urllib.request.urlopen(req) as response:
            return json.loads(response.read().decode('utf-8'))
    except urllib.error.HTTPError as e:
        print(f"Error {e.code} on {path}: {e.read().decode('utf-8')}")
        return None

# Create 5 teachers
for i in range(1, 6):
    userId = f"new_teacher{i}"
    email = f"teacher{i}@sms.com"
    name = f"Teacher {i}"
    password = "password123"
    
    # Create Auth User
    user = api_call("/users", "POST", {
        "userId": userId,
        "email": email,
        "password": password,
        "name": name
    })
    
    # Create Profile Doc
    api_call(f"/databases/{database_id}/collections/profiles/documents", "POST", {
        "documentId": userId,
        "data": {
            "user_id": userId,
            "full_name": name,
            "email": email,
            "role": "teacher",
            "is_active": True
        }
    })
    
    # Create Teacher Doc
    api_call(f"/databases/{database_id}/collections/teachers/documents", "POST", {
        "documentId": userId,
        "data": {
            "profile_id": userId,
            "full_name": name,
            "email": email
        }
    })
    print(f"Created teacher: {email} / {password}")

# Create 5 students
for i in range(1, 6):
    userId = f"new_student{i}"
    email = f"student{i}@sms.com"
    name = f"Student {i}"
    password = "password123"
    
    # Create Auth User
    user = api_call("/users", "POST", {
        "userId": userId,
        "email": email,
        "password": password,
        "name": name
    })
    
    # Create Profile Doc
    api_call(f"/databases/{database_id}/collections/profiles/documents", "POST", {
        "documentId": userId,
        "data": {
            "user_id": userId,
            "full_name": name,
            "email": email,
            "role": "student",
            "is_active": True,
            "class_id": "69b25a3f98d506126b7b"
        }
    })
    
    # Create Student Doc
    api_call(f"/databases/{database_id}/collections/students/documents", "POST", {
        "documentId": userId,
        "data": {
            "profile_id": userId,
            "enrollment_number": f"STU2026{i:03d}",
            "class_id": "69b25a3f98d506126b7b"
        }
    })
    print(f"Created student: {email} / {password}")

# Add the already existing teacher001 into the teachers collection so it works as well
api_call(f"/databases/{database_id}/collections/teachers/documents", "POST", {
    "documentId": "teacher001",
    "data": {
        "profile_id": "teacher001",
        "full_name": "Teacher User",
        "email": "teacher@sms.com"
    }
})

print("Done")

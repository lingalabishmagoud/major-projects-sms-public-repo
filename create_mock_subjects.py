import urllib.request
import json
import uuid

endpoint = "https://fra.cloud.appwrite.io/v1"
project_id = "69af2aab002f350ca4b1"
api_key = "standard_1b5f1f5879780a27ec3644e5daf34466fa9a94c632465ca7d64c8f279bf9242997b507d32b8c555b9756b68ca56a67c7589c44fa55896633cc0ae5e76a6728a93dcc53a0c08fe945dc589e086416046585753b526bb07346a47f633111692114d177efcfb91e2b942c83eb9360167dda17ff059fbad8565fa619a8dba1f01cf3"
database_id = "sms_main_db"
class_id = "69b25a3f98d506126b7b"
teacher_id = "teacher001"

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
            if response.status == 204:
                return {}
            return json.loads(response.read().decode('utf-8'))
    except urllib.error.HTTPError as e:
        print(f"Error {e.code} on {path}: {e.read().decode('utf-8')}")
        return None

new_subjects = [
    {"name": "Mathematics", "code": "Math"},
    {"name": "Physics", "code": "Phy"},
    {"name": "Chemistry", "code": "Chem"},
    {"name": "English", "code": "Eng"},
    {"name": "Laboratory", "code": "Lab"},
    {"name": "Computer Science", "code": "CS"},
    {"name": "Sports", "code": "Sports"},
    {"name": "Library", "code": "Lib"},
    {"name": "Seminar", "code": "Seminar"},
    {"name": "Club Activities", "code": "Club"},
    {"name": "Mentoring", "code": "Mentoring"},
    {"name": "Extra Curricular", "code": "Extra"}
]

existing_subs = api_call(f"/databases/{database_id}/collections/subjects/documents?limit=100", "GET")
ex_sub_map = {}
if existing_subs:
    for doc in existing_subs.get('documents', []):
        ex_sub_map[doc['code']] = doc['$id']

subject_ids = {}

for sub in new_subjects:
    code = sub['code']
    if code in ex_sub_map:
        subject_ids[code] = ex_sub_map[code]
        print(f"Subject {code} already exists.")
    else:
        resp = api_call(f"/databases/{database_id}/collections/subjects/documents", "POST", {
            "documentId": "unique()",
            "data": {
                "name": sub['name'],
                "code": sub['code']
            }
        })
        if resp and '$id' in resp:
            subject_ids[code] = resp['$id']
            print(f"Created subject {code} with ID {resp['$id']}")

class_subs = api_call(f"/databases/{database_id}/collections/class_subjects/documents?limit=100", "GET")
assigned = {}
if class_subs:
    for doc in class_subs.get('documents', []):
        if doc['class_id'] == class_id:
            assigned[doc['subject_id']] = doc['$id']

for code, sub_id in subject_ids.items():
    if sub_id in assigned:
        doc_id = assigned[sub_id]
        print(f"Updating existing assignment for {code}")
        api_call(f"/databases/{database_id}/collections/class_subjects/documents/{doc_id}", "PATCH", {
            "data": {
                "teacher_id": teacher_id
            }
        })
    else:
        print(f"Assigning {code} to class with teacher {teacher_id}")
        api_call(f"/databases/{database_id}/collections/class_subjects/documents", "POST", {
            "documentId": "unique()",
            "data": {
                "class_id": class_id,
                "subject_id": sub_id,
                "teacher_id": teacher_id
            }
        })

print("Done")

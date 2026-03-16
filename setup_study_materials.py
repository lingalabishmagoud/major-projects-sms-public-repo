import urllib.request
import json
import time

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
    if data is not None:
        req.data = json.dumps(data).encode('utf-8')
    
    try:
        with urllib.request.urlopen(req) as response:
            res_data = response.read().decode('utf-8')
            return json.loads(res_data) if res_data else {}
    except urllib.error.HTTPError as e:
        print(f"Error {e.code} on {method} {path}: {e.read().decode('utf-8')}")
        return None

def main():
    print("Setting up Study Materials...")

    # 1. Create Storage Bucket
    bucket_id = "study_materials_bucket"
    print("Creating Storage Bucket...")
    res = api_call("/storage/buckets", "POST", {
        "bucketId": bucket_id,
        "name": "Study Materials",
        "fileSecurity": False,
        "permissions": [
            "read(\"users\")",
            "create(\"users\")",
            "update(\"users\")",
            "delete(\"users\")"
        ]
    })
    if res:
        print("Bucket created successfully (or already exists).")

    # 2. Create Collection
    collection_id = "study_materials"
    print("Creating Collection...")
    res = api_call(f"/databases/{database_id}/collections", "POST", {
        "collectionId": collection_id,
        "name": "Study Materials",
        "documentSecurity": False,
        "permissions": [
            "read(\"users\")",
            "create(\"users\")",
            "update(\"users\")",
            "delete(\"users\")"
        ]
    })
    
    # 3. Create Attributes
    attributes = [
        {"key": "title", "type": "string", "size": 255, "required": True},
        {"key": "type", "type": "string", "size": 50, "required": True},
        {"key": "size", "type": "string", "size": 50, "required": True},
        {"key": "file_id", "type": "string", "size": 255, "required": False},
        {"key": "class_id", "type": "string", "size": 50, "required": True},
        {"key": "subject_id", "type": "string", "size": 50, "required": False},
        {"key": "teacher_id", "type": "string", "size": 50, "required": False},
        {"key": "file_url", "type": "string", "size": 1024, "required": False},
    ]
    
    for attr in attributes:
        print(f"Creating attribute: {attr['key']}")
        url = f"/databases/{database_id}/collections/{collection_id}/attributes/string"
        payload = {
            "key": attr["key"],
            "size": attr["size"],
            "required": attr["required"]
        }
        api_call(url, "POST", payload)
        time.sleep(1) # Wait for attribute compilation

    print("Setup completed. You might need to wait a few seconds for attributes to be fully available.")

    # 4. Insert dummy data (Optional)
    print("Inserting dummy study materials...")
    class_id = "69b25a3f98d506126b7b" # From mock users script
    
    dummy_materials = [
        {"title": "Unit 1: Introduction to AI", "type": "PDF", "size": "2.4 MB", "class_id": class_id, "file_url": "https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf"},
        {"title": "Graph Theory Notes", "type": "DOC", "size": "1.1 MB", "class_id": class_id, "file_url": "https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf"},
        {"title": "Lab Manual - Experiment 5", "type": "PDF", "size": "500 KB", "class_id": class_id, "file_url": "https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf"},
        {"title": "Previous Year Papers", "type": "ZIP", "size": "15 MB", "class_id": class_id, "file_url": "https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf"},
        {"title": "Another Class Material", "type": "PDF", "size": "1.5 MB", "class_id": "some_other_class", "file_url": "https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf"}
    ]
    
    for i, mat in enumerate(dummy_materials):
        res = api_call(f"/databases/{database_id}/collections/{collection_id}/documents", "POST", {
            "documentId": "unique()",
            "data": mat,
            "permissions": ["read(\"users\")"]
        })
        if res:
            print(f"Inserted document {i+1}")
        else:
            print(f"Failed to insert document {i+1}")
            
if __name__ == '__main__':
    main()

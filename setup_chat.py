import time
from appwrite.client import Client
from appwrite.services.databases import Databases
from appwrite.permission import Permission
from appwrite.role import Role

client = Client()
client.set_endpoint('http://localhost/v1')
client.set_project('student_management_system')
client.set_key('fb3268ad8aa657683935ee573ba0bb183da65ebc40fb2b7617f7d3ddf81744b8ee3cd9af8f8dbda41ccbbb4b104692debe357e62dcb994f29ed6d3ef9dbb18e69ac967ac4f826620ca9e1a5f6e81fa2c46231c5cfcf80ec6efdd79119c6233ba7fd95000dedcf9c988efcc8cb76db2e424268e31fc576f3f00f0aa3b02cc4b53')

databases = Databases(client)
db_id = 'sms_main_db'

collections_to_create = [
    {
        'id': 'conversations',
        'name': 'Conversations',
        'attributes': [
            {'type': 'string', 'key': 'type', 'size': 50, 'required': True}, # "group" or "private"
            {'type': 'string', 'key': 'name', 'size': 255, 'required': False},
            {'type': 'string', 'key': 'class_id', 'size': 50, 'required': False},
            {'type': 'string', 'key': 'created_by', 'size': 50, 'required': False},
        ]
    },
    {
        'id': 'conversation_members',
        'name': 'Conversation Members',
        'attributes': [
            {'type': 'string', 'key': 'conversation_id', 'size': 50, 'required': True},
            {'type': 'string', 'key': 'user_id', 'size': 50, 'required': True}, # profile_id
            {'type': 'string', 'key': 'role', 'size': 50, 'required': True}, # "admin" or "member"
        ]
    },
    {
        'id': 'messages',
        'name': 'Messages',
        'attributes': [
            {'type': 'string', 'key': 'conversation_id', 'size': 50, 'required': True},
            {'type': 'string', 'key': 'sender_id', 'size': 50, 'required': True}, # profile_id
            {'type': 'string', 'key': 'text', 'size': 5000, 'required': True},
            {'type': 'boolean', 'key': 'is_deleted', 'required': False, 'default': False},
            {'type': 'datetime', 'key': 'created_at', 'required': False},
        ]
    }
]

perms = [
    Permission.read(Role.users()),
    Permission.create(Role.users()),
    Permission.update(Role.users()),
    Permission.delete(Role.users())
]

for col in collections_to_create:
    try:
        databases.create_collection(db_id, col['id'], col['name'], permissions=perms)
        print(f"Created collection: {col['name']}")
    except Exception as e:
        print(f"Collection {col['name']} might exist: {e}")
        
    for attr in col['attributes']:
        try:
            if attr['type'] == 'string':
                databases.create_string_attribute(db_id, col['id'], attr['key'], attr['size'], attr['required'])
            elif attr['type'] == 'boolean':
                databases.create_boolean_attribute(db_id, col['id'], attr['key'], attr['required'], default=attr.get('default'))
            elif attr['type'] == 'datetime':
                databases.create_datetime_attribute(db_id, col['id'], attr['key'], attr['required'])
            print(f"  Added/Requested attribute: {attr['key']}")
        except Exception as e:
            print(f"  Attribute error: {attr['key']} - {e}")
    time.sleep(2) # Give attributes a little time to provision

print("Migration script finished.")

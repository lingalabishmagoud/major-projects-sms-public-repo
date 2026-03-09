# SPEC.md — Project Specification

> **Status**: `FINALIZED`

## Vision
A comprehensive Student Management System with dedicated applications for students, teachers, and administrators, leveraging a shared Flutter monorepo and a Supabase backend to streamline campus operations, communications, and academic tracking.

## Goals
1. Provide students with access to their timetables, grades, attendance, and campus announcements.
2. Enable teachers to manage classes, attendance, and grades efficiently.
3. Equip administrators with a command center for system health monitoring, user management, and security controls.

## Non-Goals (Out of Scope)
- Web-based version of the applications (currently focused on mobile apps).

## Users
- **Students**: To view academic progress and participate in campus voice.
- **Teachers**: To manage their assigned subjects and student records.
- **Administrators**: To oversee system operations and manage roles.

## Constraints
- **Technical**: Must use Flutter for UI, Riverpod for state management, and Supabase for backend/auth. Apps must share core logic via the `shared` package.

## Success Criteria
- [ ] Students can successfully log in and view their data.
- [ ] Teachers can submit grades and attendance.
- [ ] Administrators can handle system-level issues via the dashboard.

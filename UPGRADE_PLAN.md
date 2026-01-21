# Upgrade Plan

1. **Shared Design System**:
   - Create `AppTheme` with specific palettes for Student (Blue), Teacher (Green), Admin (Purple).
   - Create reusable `GradientButton` and `StyledCard` widgets.

2. **Signup Pages**:
   - create `SignupScreen` for Student & Teacher apps.
   - Use `Supabase.auth.signUp` with `data` for roles.

3. **UI Polish**:
   - **Student Dashboard**: Add gradients and progress animations.
   - **Timetable**: Improve visual layout.
   - **Teacher Dashboard**: Enhanced stats cards.
   - **Admin Users**: Better list item styling.

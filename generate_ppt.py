from pptx import Presentation
from pptx.util import Inches, Pt

def create_presentation():
    prs = Presentation()

    # Helper to add a slide with title and content
    def add_slide(title, content_lines):
        slide_layout = prs.slide_layouts[1] # Title and Content
        slide = prs.slides.add_slide(slide_layout)
        title_shape = slide.shapes.title
        title_shape.text = title
        
        body_shape = slide.shapes.placeholders[1]
        tf = body_shape.text_frame
        
        for line in content_lines:
            if isinstance(line, dict):
                p = tf.add_paragraph()
                p.text = line['text']
                p.level = 0
                if 'bold' in line and line['bold']:
                    p.font.bold = True
                
                for sub in line.get('sub', []):
                    p_sub = tf.add_paragraph()
                    p_sub.text = sub
                    p_sub.level = 1
            else:
                p = tf.add_paragraph()
                p.text = line
                p.level = 0

    # Slide 1: Title Slide
    slide_layout = prs.slide_layouts[0] # Title Slide
    slide = prs.slides.add_slide(slide_layout)
    title = slide.shapes.title
    subtitle = slide.shapes.placeholders[1]
    
    title.text = "Mini Project\nStudent Management System App"
    subtitle.text = "Presented by\n[Your Names]\n\nGuide\n[Guide Name]\n\nDate\nJanuary 2026"

    # Slide 2: Project Overview
    add_slide("Project Overview", [
        {"text": "Objective", "bold": True, "sub": [
            "To develop a comprehensive mobile application that automates academic administrative tasks.",
            "To provide an efficient platform for managing student attendance, marks, and timetables.",
            "To enhance communication transparency between students, teachers, and administrators."
        ]},
        {"text": "Scope", "bold": True, "sub": [
            "The system comprises three distinct interfaces: Student, Teacher, and Administrator.",
            "Key features include digital attendance tracking, real-time grade viewing, and schedule management.",
            "It also covers internal messaging and profile management for all users."
        ]},
        {"text": "Motivation", "bold": True, "sub": [
            "Traditional paper-based methods are time-consuming and prone to human error.",
            "There is a growing need for instant access to academic records from any location.",
            "Digital transformation reduces administrative workload and saves paper resources."
        ]}
    ])

    # Slide 3: Literature Survey – Paper 1
    add_slide("Literature Survey – Paper 1", [
        {"text": "Problem, Input, Output", "bold": True, "sub": [
            "Problem: Managing attendance manually leads to calculation errors and loss of records.",
            "Input: Daily manual entry of student presence in physical registers.",
            "Output: Monthly statistical reports generated manually at the end of the term."
        ]},
        {"text": "Methodology", "bold": True, "sub": [
            "Developed a web-based portal using PHP and MySQL for data management.",
            "The system was hosted on a local intranet server within the college campus."
        ]},
        {"text": "Observations / Gaps Identified / Limitations of Existing Work", "bold": True, "sub": [
            "The system was not responsive on mobile devices, making it hard to use on the go.",
            "Access was restricted to the campus network, preventing remote usage.",
            "It lacked immediate notification features for students regarding their status."
        ]}
    ])

    # Slide 4: Literature Survey – Paper 2
    add_slide("Literature Survey – Paper 2", [
        {"text": "Problem, Input, Output", "bold": True, "sub": [
            "Problem: Students frequently missed classes due to lack of timely updates on schedule changes.",
            "Input: Static timetable files and notice board announcements.",
            "Output: Information was often delayed, leading to confusion among students."
        ]},
        {"text": "Methodology", "bold": True, "sub": [
            "Created a standalone Android application using SQLite for internal storage.",
            "Users had to manually sync their devices to update the latest data."
        ]},
        {"text": "Observations / Gaps Identified / Limitations of Existing Work", "bold": True, "sub": [
            "Data stored locally on the device is at risk of being lost if the phone is damaged.",
            "There was no real-time connection between the teacher's updates and the student's view.",
            "It did not support iOS devices, leaving out a portion of the user base."
        ]},
        {"text": "Key Findings", "bold": True, "sub": [
            "Mobile applications significantly improve user verification but require cloud integration.",
            "Real-time data flow is essential for a student management system to be truly effective."
        ]}
    ])

    # Slide 5: Comparison & Insights
    add_slide("Comparison & Insights", [
        {"text": "Similarities", "bold": True, "sub": [
            "Both existing and proposed systems allow for digital record-keeping of student data.",
            "They both require different levels of access for students and faculty members.",
            "The primary goal is always to reduce the manual effort involved in academic administration."
        ]},
        {"text": "Differences", "bold": True, "sub": [
            "Existing systems largely rely on local servers or specific hardware like college computers.",
            "The proposed system uses cloud technology, allowing access from personal smartphones anywhere.",
            "Current solutions often have a delay in updates, whereas the proposed system offers real-time synchronization."
        ]}
    ])

    # Slide 6: Gaps & Project Direction
    add_slide("Gaps & Project Direction", [
        {"text": "What needs to be done?", "bold": True, "sub": [
            "Develop a system that eliminates the delay between data entry and data availability.",
            "Ensure the application is cross-platform so it works seamlessly on both Android and iOS.",
            "Create a user-friendly interface that requires minimal training for staff and students."
        ]},
        {"text": "How will your project address it?", "bold": True, "sub": [
            "By using Flutter to build a single codebase that runs natively on multiple platforms.",
            "By integrating Supabase to handle secure authentication and instant database updates.",
            "By designing a clean, intuitive UI that prioritizes essential information like attendance and grades."
        ]}
    ])

    # Slide 7: Proposed Methodology
    add_slide("Proposed Methodology", [
        {"text": "Proposed Problem", "bold": True, "sub": [
            "Institutions currently lack a unified platform that integrates attendance, grades, and communication in real-time.",
            "Fragmented tools lead to data redundancy and administrative inefficiencies."
        ]},
        {"text": "Approach (Methodology)", "bold": True, "sub": [
            "Agile development process to build and test features incrementally.",
            "Role-based architecture ensures Students, Teachers, and Admins see only relevant data.",
            "Implementation of live data streams to reflect changes instantly across all user devices."
        ]},
        {"text": "Hardware and Software Requirements", "bold": True, "sub": [
            "Hardware: Standard Development Computers, Android/iOS Mobile Devices for testing.",
            "Software: VS Code IDE, Git for version control, Android Studio/Xcode."
        ]},
        {"text": "Tools and Technologies (Tech Stack)", "bold": True, "sub": [
            "Frontend: Flutter (Dart) for a responsive and consistent mobile UI.",
            "Backend: Supabase for PostgreSQL database, Auth, and Realtime subscriptions."
        ]}
    ])

    output_path = "Student_Management_System_v2.pptx"
    prs.save(output_path)
    print(f"Presentation saved to {output_path}")

if __name__ == "__main__":
    create_presentation()

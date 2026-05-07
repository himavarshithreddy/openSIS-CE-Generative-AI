# openSIS Community Edition - Documentation

## 1. Product Overview

### Problem Solved
Educational institutions range from small trade schools to large K-12 districts. Managing student data, grades, attendance, scheduling, and medical records on paper or disjointed spreadsheets is inefficient and error-prone. **openSIS Community Edition** solves this by providing a centralized, secure, and web-based Student Information System (SIS) to manage all aspects of school operations.

### Target Users
*   **School Administrators**: To configure school years, calendars, and manage staff/student populations.
*   **Teachers**: To take attendance, enter grades, and track student progress.
*   **Students**: To view schedules, grades, and transcripts.
*   **Parents**: To monitor their children's attendance and academic performance.

### Core Workflow
1.  **SysAdmin** sets up the School Year, Calendar, and Grade Levels.
2.  **Registrar** enrolls students and assigns them to courses/sections.
3.  **Teachers** log in daily to take attendance and enter assignment grades.
4.  **System** calculates GPA, generates report cards, and tracks transcripts automatically.

### System Flow (Plain English)
A user (e.g., a teacher) visits the web portal and logs in. The system verifies their credentials and role. Upon success, they are presented with a dashboard relevant to their role (e.g., a list of their classes). When they click "Take Attendance", the browser sends a request to the server. The server retrieves the student list for that class from the database and sends back a page where the teacher marks "Present" or "Absent". When saved, this data is instantly updated in the central database, making it visible to administrators and parents immediately.

---

## 2. System Architecture

The system follows a classic **Monolithic Web Application** architecture, specifically the LAMP/WAMP stack pattern.

### High-Level Architecture
1.  **Client (Browser)**: The user interface is rendered in the browser. It is primarily Server-Side Rendered (SSR) HTML, enhanced with JavaScript (jQuery) for interactivity (popups, form validation, date pickers).
2.  **Web Server (Apache/Nginx)**: Handles HTTP requests. It acts as the gatekeeper, serving static assets (CSS/JS/Images) and acting as the host for the PHP application.
3.  **Application Logic (PHP)**: This is the core of the system.
    *   **Entry Point**: `index.php` initializes the session and authentication.
    *   **Router/Dispatcher**: `Modules.php` and `Ajax.php` act as routers, including the specific PHP script needed for the requested feature (e.g., `modules/students/Student.php`).
    *   **Business Logic**: Embedded directly within module files (e.g., `modules/grades/InputFinalGrades.php`).
4.  **Database (MySQL/MariaDB)**: Stores all persistent data including user profiles, grades, schedules, and configuration. The application connects via a custom abstraction layer (`DatabaseInc.php`).

### Request Lifecycle
1.  **User Action**: User clicks "Save Student" in the browser.
2.  **HTTP Request**: A `POST` request is sent to `Modules.php` (or a specific module file) with form data.
3.  **Authentication**: The system checks `$_SESSION` to ensure the user is logged in and authorized.
4.  **Processing**: The PHP script sanitizes input (cleaning SQL injection risks), validates logic (e.g., "does this student ID exist?"), and constructs a SQL query.
5.  **Database Interaction**: `DBQuery()` executes the SQL update against the MySQL database.
6.  **Response**: The server generates new HTML reflecting the changes (or a success message) and sends it back to the browser to render.

---

## 3. Tech Stack

### Core Technologies
*   **Language**: **PHP 8.x**. Chosen for its ubiquity, ease of deployment, and deep integration with web servers. It handles all server-side logic.
*   **Database**: **MySQL 5.7+ / 8.0 or MariaDB 10.4+**. Relational database chosen for structured data integrity (Foreign Keys, ACID compliance) essential for student records.
*   **Web Server**: **Apache 2.4+** (recommended). Uses `.htaccess` for rewrite rules and security.

### libraries & Frameworks
*   **Frontend Library**: **jQuery**. Used for DOM manipulation, AJAX requests (`Ajax.js`), and handling UI events.
*   **PDF Generation**: **F2PDF / TCPDF** (implied). Used for determining "Print to PDF" functionality for report cards/transcripts.
*   **Authentication**: Custom session-based authentication (`LoginInc.php`, `AuthCryp.php`).
*   **Database Abstraction**: Custom `ConnectionClass.php` wrapper around PHP's `mysqli` extension.

---

## 4. Frontend Documentation

 The frontend is a mix of **HTML5** and **PHP-generated markup**.

### Folder Structure
*   `assets/`: Images, CSS, and third-party plugins.
*   `js/`: Custom JavaScript files.
    *   `Ajax.js`: Handles asynchronous requests.
    *   `Validation.js`: Form validation logic.
*   `themes/`: (If applicable) CSS for styling the application.

### Key Concepts
*   **State Handling**: State is primarily maintained on the **Server** via PHP Sessions (`$_SESSION`). The frontend is largely stateless, rendering whatever the server tells it to.
*   **UI Flow**:
    *   The main layout is defined in `Warehouse.php` (Header, Footer, Menu).
    *   Modules are loaded dynamically into the main content area.
*   **Interactivity**: jQuery listeners attach to DOM elements. For example, selecting a school from a dropdown might trigger an AJAX call to reload the "Grade Levels" dropdown without refreshing the whole page.
*   **Error Handling**: PHP checks for errors (e.g., "Invalid input") and populates an `$error` array. The frontend checks if this array has content and renders a red alert box if true.

---

## 5. Backend Documentation

The backend is organized by **Functional Modules**.

### Folder Structure
*   `modules/`: Contains the business logic.
    *   `students/`: Student profiles, enrollment, contact info.
    *   `grades/`: Gradebook, report cards, GPA calculations.
    *   `scheduling/`: Scheduler, course requests, drops/adds.
    *   `attendance/`: Daily and period-based attendance.
    *   `users/`: User management (Staff, Parents, Students).
*   `functions/`: Shared helper functions.
    *   `DatabaseInc.php`: Database connection and query wrapper.
    *   `ParamLibFnc.php`: Input sanitization.
*   `api/`: REST-like endpoints for external access.

### Logic Flow
*   **Routing**: There is no central "routes file". The URL path directly corresponds to the file path (e.g., `modules/students/Student.php` runs the Student profile logic).
*   **Authorization**: Every file starts by checking permissions. `User('PROFILE')` checks if the logged-in user (Admin, Teacher, Parent) has rights to access that specific page.
*   **Request Validation**: Inputs are cleaned using `clean_param()` or custom cleaning functions to prevent XSS and SQL Injection.

---

## 6. API Documentation

The system includes a basic API layer allowing external systems to retrieve data.

### Authentication
API calls must include `api_key` and `api_secret` parameters in the query string or body.

### Endpoints (Example: Enrollment Info)

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| **GET / POST** | `/api/StudentEnrollmentInfo.php` | Retrieves student enrollment data for a specific year. |

**Request Parameters:**

| Parameter | Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `api_key` | String | Yes | Your API Key. |
| `api_secret` | String | Yes | Your API Secret. |
| `format` | String | Yes | Response format: `json` or `xml`. |
| `sch_year` | Int | Yes | The school year (e.g., `2023`). |

**Response (JSON Example):**
```json
{
  "data": {
    "2023": {
      "High School": {
        "101": {
          "STUDENT_ID": "101",
          "FIRST_NAME": "John",
          "LAST_NAME": "Doe",
          "ENROLLMENT_INFO": { ... }
        }
      }
    }
  }
}
```

**Internal Process:**
1.  Validates `api_key`/`api_secret` against `api_info` table.
2.  Queries `student_enrollment`, `students`, and `schools` tables joined by `SYEAR`.
3.  Formats the array into JSON/XML and outputs raw data.

---

## 7. Data Flow

### Example: Teacher Enters a Grade

1.  **User Input**: Teacher enters "95" for "Assignment 1" in the Gradebook grid.
2.  **Processing (Frontend)**: `Validation.js` ensures the input is numeric.
3.  **Transport**: Form performs a `POST` to `modules/grades/Grades.php`.
4.  **Processing (Backend)**:
    *   Script receives `$_POST['val']`.
    *   Checks if the Gradebook is "Open" for editing.
    *   Calculates if this changes the Quarter Average.
5.  **Storage**:
    *   `UPDATE gradebook_grades SET POINTS='95' ...`
    *   Trigger functionality might verify if `course_period` needs a sync.
6.  **Scoring & Output**:
    *   The page reloads.
    *   The "Quarter Average" column is re-calculated based on the new score.
    *   The updated grid is rendered back to the teacher.

---

## 8. Limitations & Future Improvements

### Technical Limitations
*   **Monolithic Structure**: Hard to scale individual components (e.g., just the grading engine) separately.
*   **Server-Side Rendering**: The UI is not as reactive as a modern SPA (Single Page App). Page reloads are frequent.
*   **Database Coupling**: Logic is tightly coupled to the MySQL schema, making it hard to switch DB providers or migrate structure.

### Future Improvements
1.  **Restful API v2**: Develop a comprehensive, documented REST API using standard verbs (GET, POST, PUT, DELETE) for all modules, not just read-only info.
2.  **Modern Frontend**: Migrating key modules (like the Gradebook) to Vue.js or React for a smoother, Excel-like user experience.
3.  **Composer Support**: Modernize dependency management using PHP Composer.
4.  **Security**: Implement modern CSRF tokens and stricter typing throughout the codebase.

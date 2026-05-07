[EXTERNAL_UI_GUIDE.md](file:///C:/Users/Himavarshith%20Reddy/.gemini/antigravity/brain/13aa1b38-7684-49f3-9431-bf84d9a98cd6/EXTERNAL_UI_GUIDE.md)

# External UI Development Guide

This guide is for developers who want to build a **completely new, modern User Interface** (e.g., using React, Vue, Svelte, or Mobile Apps) that runs on top of the existing openSIS Community Edition backend, utilizing its Database and logic *without* replacing the existing legacy UI.

## 1. Architecture Strategy

Since openSIS CE is a monolithic PHP application with server-side rendering and a limited read-only API, the best approach for a *complete* external UI is a **Direct Database + Headless Architecture**.

### The Hybrid Approach (Recommended)
*   **Reads (Data Fetching):** Connect directly to the MySQL/MariaDB database. This is the only way to get full access to all data (Grades, Attendance, Schedule, etc.) without writing hundreds of new PHP API endpoints.
*   **Writes (Actions):** Connect directly to the MySQL/MariaDB database, but *carefully* replicate the business logic found in the PHP modules.
*   **Authentication:** Validate user credentials directly against the `login_authentication` table using standard crypto libraries.

> **⚠️ CRITICAL WARNING**: Direct database manipulation requires strict adherence to the existing schema. You must ensure you are populating all required Foreign Keys and respecting the `SYEAR` (School Year) and `SCHOOL_ID` context for every query.

---

## 2. Authentication (How to Login)

The openSIS authentication system is straightforward and can be replicated in any language (Node.js, Python, split-stack PHP).

### Database Table
*   **Table**: `login_authentication`
*   **Key Columns**:
    *   `USERNAME`: User's login name.
    *   `PASSWORD`: Bcrypt hashed password.
    *   `USER_ID`: ID linking to `staff`, `students`, or `parent_info`.
    *   `PROFILE_ID`: ID linking to `user_profiles` (identifies if user is Admin, Teacher, Student, etc.).
    *   `SCHOOL_ID`: The default school for this user.

### Verification Logic
openSIS uses PHP's standard `password_hash` and `password_verify` functions (typically Bcrypt).

#### Example: Node.js / Next.js Login Handler
You can verify openSIS passwords using the `bcrypt` library.

```javascript
import mysql from 'mysql2/promise';
import bcrypt from 'bcrypt';

async function login(username, password) {
  const connection = await mysql.createConnection(process.env.DATABASE_URL);
  
  // 1. Fetch the user record (Case Insensitive username check)
  const [rows] = await connection.execute(
    'SELECT * FROM login_authentication WHERE UPPER(USERNAME) = UPPER(?)', 
    [username]
  );

  if (rows.length === 0) return { error: 'User not found' };

  const user = rows[0];

  // 2. Verify Password (Bcrypt)
  const match = await bcrypt.compare(password, user.PASSWORD);

  if (!match) return { error: 'Invalid password' };

  // 3. Success! Return user info & Profile type
  // Use PROFILE_ID to check if they are Student, Staff, or Admin
  return {
    success: true,
    user: {
      id: user.USER_ID,
      username: user.USERNAME,
      profileId: user.PROFILE_ID,
      schoolId: user.SCHOOL_ID
    }
  };
}
```

---

## 3. Data Access & Context

openSIS is a **Multi-Tenant (School)** and **Multi-Year** system. Almost every table requires you to filter by `SCHOOL_ID` and `SYEAR`.

### Key Tables for UI Development

| Feature | Primary Table(s) | Key Constraints |
| :--- | :--- | :--- |
| **Students** | `students`, `student_enrollment` | Filter by `SYEAR` to get current active students. |
| **Staff/Teachers** | `staff`, `staff_school_relationship` | Check `staff_school_relationship` for active status in current year. |
| **Attendance** | `attendance_calendar`, `course_period_school_periods` | Complex relationships. Ensure you understand the calendar logic. |
| **Grades** | `gradebook_grades`, `report_card_grades` | `gradebook_grades` is for assignments; `report_card_grades` is for final terms. |
| **Schedule** | `schedule`, `course_periods` | `schedule` links Students to Course Periods. |

### The `SYEAR` (School Year) Concept
Do not assume there is only one active year.
1.  Query `school_years` table to find the current active year (`MARKING_PERIOD_ID` usually denotes terms/quarters).
2.  **Always** include `WHERE SYEAR = ?` in your SELECT queries to avoid showing historical data mixed with current data.

---

## 4. API & Integration Options

### option A: Reuse Existing Read-Only APIs
Existing scripts in `api/`:
*   `api/SchoolInfo.php`
*   `api/StaffInfo.php`
*   `api/StudentEnrollmentInfo.php`

**Authentication**: These use `api_key` and `api_secret` from the `api_info` table.
**Usage**: Good for initial bootstrapping or specific data syncing, but unlikely to be sufficient for a full UI.

### Option B: The `Ajax.php` Gateway
The `Ajax.php` file in the root is a dispatcher.
*   **Mechanism**: It loads modules based on `modname` parameter.
*   **Limitation**: It relies on PHP `$_SESSION['PROFILE_ID']`.
*   **Workaround**: If you host your new UI on the *same domain* (e.g., `/v2`), you can theoretically share the PHP Session cookie and use `Ajax.php` to fetch HTML fragments or data (if modified to return JSON). *Not recommended for modern SPAs.*

---

## 5. Development Workflow recommendation

### 1. Database Mirroring
Locally, set up a MySQL database mirroring the production schema. Do not develop against the live database directly.

### 2. ORM Integration (Prisma/TypeORM)
Use an ORM to inspect the database schema and generate type definitions.
*   **Prisma (`npx prisma db pull`)**: This is highly recommended. It will read the entire openSIS schema and generate a `schema.prisma` file, giving you auto-completion and type safety for all 100+ tables instantly.

### 3. Build a "BFF" (Backend for Frontend)
Do not query MySQL directly from a React/Vue Client. created a clean API layer (e.g., in Next.js API Routes or Express).
*   **Frontend**: React / Vue / Mobile App.
*   **BFF Layer**: Node.js + Prisma connecting to openSIS DB.
*   **Database**: Existing openSIS MySQL.

### 4. Handling Images/Files
Profile photos are effectively stored in the filesystem (`assets/` or other folders) or strictly referenced in DB.
*   If replacing UI, you may need to serve existing assets via a static file server pointing to the openSIS directories.

## 6. Limitations & Risks

1.  **Business Logic Duplication**:
    *   Example: When "Dropping a Student", openSIS does 5-6 updates (end enrollment, update history, refund fees, etc.).
    *   **Risk**: If your new UI just runs `DELETE FROM students`, you will break the system's integrity.
    *   **Mitigation**: Read the PHP code in `modules/students/Student.php` to understand *exactly* what SQL queries are run during an action, and replicate that transaction in your BFF.

2.  **Versioning**:
    *   If openSIS updates and changes the schema, your external UI might break. Lock your openSIS version or monitor schema changes heavily.

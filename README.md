# ResolveIT – IT Support & Complaint Management System

**ResolveIT** is a Java Servlet, JSP, JDBC, and MySQL 8 web application packaged with Apache Maven for Apache Tomcat 9. It uses **one unified role-based login page** (`login.html`) supporting both **USER** and **ADMIN** roles, separate role-based dashboards, full ticket submission, triage, admin responses, resolution notes, response history (`ticket_responses`), user directory, and profile security.

---

## Technology Stack

- **Java:** JDK 25.0.2 (`C:\Program Files\Java\jdk-25.0.2`, source compatibility Java 17)
- **Web Layer:** Java Servlets (`javax.servlet` 4.0.1) & JSP (`javax.servlet.jsp` 2.3.3)
- **Database:** MySQL 8.0 (`resolveit` schema) + MySQL Connector/J 9.4.0
- **Security:** BCrypt (`jbcrypt` 0.4), `PreparedStatement`, server-side `USER` / `ADMIN` role verification, ticket ownership enforcement, HTML escaping, HttpOnly sessions
- **Build & Server:** Apache Maven 3.10.0 & Apache Tomcat 9.0.123 (HTTP port `8081`)

---

## 1. Extract the ZIP

Extract `ResolveIT_Final.zip` in Windows PowerShell:

```powershell
Expand-Archive -Path "$env:USERPROFILE\Desktop\ResolveIT_Final.zip" -DestinationPath "C:\Projects"
cd C:\Projects\ResolveIT_Final
```

---

## 2. Configure the MySQL Database

1. Open **MySQL Workbench** and connect to your MySQL 8 server.
2. Execute [`database/schema.sql`](database/schema.sql) (safe and idempotent; preserves existing `users`, `complaints`, and `ticket_responses` records).
3. Ensure your MySQL application user has privileges on `resolveit.*`:
   ```sql
   CREATE USER IF NOT EXISTS 'resolveit_app'@'localhost' IDENTIFIED BY 'YOUR_PASSWORD';
   GRANT SELECT, INSERT, UPDATE, DELETE ON resolveit.* TO 'resolveit_app'@'localhost';
   FLUSH PRIVILEGES;
   ```
4. Create external database credentials in `<TOMCAT_HOME>\conf\resolveit-db.properties` (never hardcode real passwords in source code):
   ```powershell
   @'
   db.url=jdbc:mysql://localhost:3306/resolveit?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Kolkata
   db.user=resolveit_app
   db.password=YOUR_PASSWORD
   '@ | Set-Content -Path "C:\Users\Soumya\Downloads\apache-tomcat-9.0.123-windows-x64\apache-tomcat-9.0.123\conf\resolveit-db.properties" -Encoding UTF8
   ```
   *(Replace `YOUR_PASSWORD` with your actual MySQL password. See [`src/main/resources/db.properties.example`](src/main/resources/db.properties.example) for all configuration options.)*

---

## 3. Build Using Maven

```powershell
cd C:\Projects\ResolveIT_Final
mvn clean package
```

Generates `target\ResolveIT.war`.

---

## 4. Deploy the WAR to Apache Tomcat 9

```powershell
Copy-Item -Force ".\target\ResolveIT.war" "C:\Users\Soumya\Downloads\apache-tomcat-9.0.123-windows-x64\apache-tomcat-9.0.123\webapps\ResolveIT.war"
```

---

## 5. Start and Stop Apache Tomcat (Port `8081`)

```powershell
# Set Java & Tomcat environment paths for the session
$env:JAVA_HOME = "C:\Program Files\Java\jdk-25.0.2"
$env:CATALINA_HOME = "C:\Users\Soumya\Downloads\apache-tomcat-9.0.123-windows-x64\apache-tomcat-9.0.123"

# Stop Tomcat
& "$env:CATALINA_HOME\bin\shutdown.bat"

# Start Tomcat
& "$env:CATALINA_HOME\bin\startup.bat"
```

---

## 6. Application URLs

- **User Registration:** `http://localhost:8081/ResolveIT/` (`index.html`)
- **Common Login Page (USER & ADMIN):** `http://localhost:8081/ResolveIT/login.html`
- **User Dashboard:** `http://localhost:8081/ResolveIT/dashboard`
- **Submit Complaint:** `http://localhost:8081/ResolveIT/complaint`
- **Ticket Details (Read-Only):** `http://localhost:8081/ResolveIT/ticket?id=<id>`
- **Profile & Security:** `http://localhost:8081/ResolveIT/profile`
- **Admin Dashboard:** `http://localhost:8081/ResolveIT/admin`
- **Manage All Tickets:** `http://localhost:8081/ResolveIT/admin/tickets`
- **Ticket Resolution Workspace:** `http://localhost:8081/ResolveIT/admin/ticket?id=<id>`
- **Registered Users:** `http://localhost:8081/ResolveIT/admin/users`

---

## 7. How to Test Ticket Resolution

1. Open `http://localhost:8081/ResolveIT/login.html`, enter a `USER` email and password, select **`USER`**, and click **Sign In** → redirects to `/ResolveIT/dashboard`.
2. Click **Submit Complaint**, enter a Wi-Fi or hardware issue, and submit (`Pending` status).
3. Click **Logout**, open `http://localhost:8081/ResolveIT/login.html`, enter your `ADMIN` email and password, select **`ADMIN`**, and click **Sign In** → redirects to `/ResolveIT/admin`.
   - *(Selecting the wrong role displays `"Your selected role does not match your registered account role."`)*
4. Open **Manage All Tickets** (`/admin/tickets`) and click **Open / Manage** on the ticket to open the **Ticket Resolution Workspace** (`/admin/ticket?id=<id>`).
5. Change status to `In Progress`, add an **Admin Response**, and click **Save Update & Response**. Then enter **Resolution Notes**, mark status `Resolved`, and click **Save Update & Response**.
6. Sign back in as the `USER` at `login.html` (`USER` role) and confirm the updated `Resolved` status and Admin Response appear on **My Dashboard** and **Ticket Details**.

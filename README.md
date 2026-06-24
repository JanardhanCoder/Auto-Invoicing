# 🚀 Auto Invoicing for Microsoft Dynamics 365 Business Central

## 📋 Overview

Auto Invoicing is a custom Microsoft Dynamics 365 Business Central solution that automates invoice generation for Property Payment Plans.

Users create an Invoice Batch by selecting a Property and Due Date Range. The system automatically identifies due payment plan installments, generates batch lines, creates and posts sales invoices, and sends invoice notifications directly to customers via email.

---

## ✨ Key Features

✅ Property-wise invoice batch generation

✅ Due Date From & Due Date To filtering

✅ Automatic retrieval of due payment plan installments

✅ Unit-wise installment tracking within a property

✅ Automatic sales invoice creation

✅ Automatic sales invoice posting

✅ Automatic customer email notifications

✅ PDF invoice generation and attachment

✅ Duplicate invoice prevention

✅ Batch processing and audit tracking

✅ Status tracking (Open, Posted, Failed)

✅ Business Central SaaS Compatible

---

## 🔄 Process Flow

### Step 1️⃣ Create Invoice Batch

* Enter Batch No.
* Select Property No.
* Enter Due Date From
* Enter Due Date To
* Select Posting Date

### Step 2️⃣ Generate Batch Lines

The system automatically:

🔍 Scans property payment plans

📅 Identifies installments due within the selected period

📝 Creates invoice batch lines

### Step 3️⃣ Create & Post Invoices

The system automatically:

🧾 Creates Sales Invoices

✅ Posts Sales Invoices

🔢 Updates Posted Invoice Numbers

### Step 4️⃣ Customer Notification

📄 Generates Invoice PDF

📧 Sends invoice to customer email address

📚 Updates processing history and audit logs

---

## 📊 Batch Header Information

| Field            | Description            |
| ---------------- | ---------------------- |
| 🆔 Batch No.     | Unique Batch Number    |
| 🏢 Property No.  | Selected Property      |
| 📅 Due Date From | Start Date Filter      |
| 📅 Due Date To   | End Date Filter        |
| 📝 Posting Date  | Invoice Posting Date   |
| 🔖 Status        | Open / Posted / Failed |

---

## 📑 Batch Line Information

| Field                | Description              |
| -------------------- | ------------------------ |
| 👤 Customer No.      | Customer Number          |
| 🏢 Property No.      | Property Number          |
| 🏠 Unit No.          | Unit Number              |
| 📄 Plan Line No.     | Payment Plan Installment |
| 📅 Due Date          | Installment Due Date     |
| 💰 Amount            | Invoice Amount           |
| 🔖 Status            | Processing Status        |
| 🧾 Sales Invoice No. | Generated Invoice        |
| ✅ Posted Invoice No. | Posted Invoice Number    |
| 📧 Email To          | Customer Email Address   |

---

## 🏢 Business Scenario

### Example

**Property:** DG

**Due Date Range**

📅 From Date: 01-Jan-2026

📅 To Date: 24-Jun-2026

### System Actions

✔️ Identifies all due installments

✔️ Creates invoice batch lines

✔️ Generates sales invoices

✔️ Posts sales invoices

✔️ Updates posted invoice numbers

✔️ Generates invoice PDFs

✔️ Sends customer email notifications

✔️ Updates audit and processing logs

---

## 🎯 Benefits

🚀 Eliminates manual invoice preparation

⚡ Accelerates customer billing

🎯 Improves billing accuracy

📧 Automates customer communication

🔍 Provides complete auditability

📈 Scales efficiently for large property portfolios

💼 Reduces operational effort

---

## 🛠️ Technology Stack

* Microsoft Dynamics 365 Business Central
* AL Language
* Job Queue Automation
* Email Management Framework
* PDF Report Generation
* Business Central SaaS

---

## 👨‍💻 Author

**Janardhan**

---

## ⭐ Project Highlights

🏢 Property-Based Invoicing

📅 Due-Date Driven Processing

🧾 Automatic Invoice Posting

📧 Automated Customer Notifications

📊 Complete Audit Trail

🚀 Fully Automated Billing Process

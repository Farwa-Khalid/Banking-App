# NeoBank – Digital Banking Application

NeoBank is a modern digital banking application built using Flutter and Firebase.  
The application simulates real-world banking functionality and supports role-based access for Admin and Customer users.

---

## Features

### Authentication
- Secure user authentication using Firebase Authentication
- Role-based login for Admin and Customer

---

### Admin Features
- View all registered users
- Manage user accounts
- Block and unblock users
- View all system transactions
- Monitor sender, receiver, amount, and transaction time
- Maintain system security and prevent misuse

---

### Customer Features
- Send money to other users
- Receive money from other users
- View personal transaction history
- Secure access to account data
- Real-time transaction updates

---

## Technologies Used
- Flutter
- Dart
- Firebase Authentication
- Firebase Firestore
- Firebase Cloud Functions (optional)

---

## User Roles

### Admin
- Full access to all users and transactions
- Authority to manage and block users

### Customer
- Can send and receive money
- Can only view their own transaction history

---

## Application Workflow
1. User registers or logs in
2. System identifies user role
3. User is redirected to role-specific dashboard
4. Transactions are processed and stored securely in Firebase

---

## Security
- Firebase authentication
- Firestore security rules
- Role-based access control
- Blocked users restricted from performing transactions

---

## Project Purpose
This project demonstrates:
- Full-stack mobile application development
- Secure financial transaction handling
- Real-time database integration
- Role-based system design

---

## Future Enhancements
- Biometric authentication
- Transaction limits
- Bank statements and reports
- Push notifications
- Admin analytics dashboard



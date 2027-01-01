# iEvidence – Digital Evidence Management System

## Overview

iEvidence is an iOS application designed to securely collect, manage, verify, and report digital evidence.

This project is developed as a Final Year Project (FYP) using Swift and UIKit.

## UI preview

[Watch the 33-second silent iPhone simulator walkthrough](Screenshots/iEvidence-Portfolio-Walkthrough.mp4) (synthetic evidence only; no audio).

Screens captured from the latest local standalone iOS build on an iPhone 12 simulator using synthetic test data. The public source may reflect an earlier UI revision.

**Light mode**

![iEvidence standalone light mode](Screenshots/standalone-light.png)

**Dark mode**

![iEvidence standalone dark mode](Screenshots/standalone-dark.png)

## Key Features

- User login interface
- Interactive dashboard
- Case creation and management
- Digital evidence collection
- Image, video, and PDF support
- SHA-256 evidence integrity verification
- AES-GCM evidence encryption
- Biometric authentication
- GPS location and device metadata collection
- Chain of custody tracking
- QR code generation and verification
- Evidence preview and sharing
- Evidence verification history
- PDF report generation
- ZIP report export
- AI analysis request interface
- Blockchain verification request interface

## Technologies Used

- Swift
- UIKit
- Xcode
- Storyboards
- Auto Layout
- MVC Architecture
- CryptoKit
- CoreLocation
- MapKit
- LocalAuthentication
- Keychain
- AVFoundation
- QuickLook
- Git and GitHub

## Run locally

```bash
git clone https://github.com/Shumail-Shehzad/IEvidence.git
cd IEvidence
open IEvidence.xcodeproj
```

In Xcode, select the IEvidence scheme and an iPhone simulator, then press Run. A physical iPhone is recommended for camera, GPS and biometric checks; configure signing with your own Apple development team for device installs.

## Suggested demo workflow

1. Sign in and create a sample case.
2. Attach a synthetic photo, video or PDF.
3. Open evidence details, inspect metadata and verify file integrity.
4. Generate or scan a QR code, inspect custody history and export a PDF report.

Use only synthetic evidence for demonstrations. Never commit real case files, signing secrets, passwords or database credentials.

## Project Status

This repository showcases the standalone native iOS application with local evidence management and verification.

AI analysis and blockchain verification interfaces are development-stage components. File hash matching demonstrates integrity, not legal admissibility or proof of origin. This is a university project, not a production evidence system.

## Developer

**Shumail Shehzad**

Junior iOS Developer | Swift | UIKit | Xcode

- [GitHub](https://github.com/Shumail-Shehzad)
- [LinkedIn](https://www.linkedin.com/in/shumail-shehzad/)

## Purpose

This project demonstrates practical iOS development skills, secure file handling, data management, and mobile application development.

Developed for educational and portfolio purposes.

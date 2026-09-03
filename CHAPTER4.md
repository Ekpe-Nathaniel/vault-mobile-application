CHAPTER 4
SYSTEM IMPLEMENTATION, TESTING AND RESULTS

4.1 Overview

This chapter presents how the VAULT system was implemented and the various screens that make up the mobile application. It also covers the testing that was carried out to make sure the system works as expected and discusses the results that came out of the testing. The chapter is basically about showing that what we built actually works and meets the objectives we set out to achieve at the beginning of the project.

VAULT is a mobile application that allows users to hide secret messages inside images using a technique called steganography combined with encryption. So before the message is hidden inside the image, it is first encrypted using AES-256-GCM which is a very strong encryption standard. What this means is that even if someone suspects there is something hidden in the image, they cannot read it without the correct password. The system uses the Least Significant Bit (LSB) technique to embed the encrypted message into the pixels of the image without noticeably changing how the image looks to the human eye.

The application was built using Flutter for the frontend which is the mobile app part that users interact with, and FastAPI which is a Python framework for the backend that handles all the processing. Communication between the mobile app and the backend is done through API calls.

4.2 User Interface

The user interface of VAULT was designed with a dark theme throughout and the goal was to make it modern looking but also straightforward to use. We did not want users to get confused about how to hide a message or how to extract one. Below is a breakdown of all the main screens and what they do.

4.2.1 Landing Page

When a user opens the app for the first time they are taken to the splash screen which serves as the landing page. It has a dark gradient background which is consistent with the overall theme of the application. There is an animated shield icon at the centre of the screen which is the logo of the application and below it the name "VAULT" is displayed in large bold letters. There is also a tagline that reads "Secure Steganography Platform" which tells the user immediately what the app is about.

The splash screen stays for about three seconds during which the shield icon scales up with a nice elastic animation effect and the tagline slides up from below. While this is happening, the application checks whether the user is already logged in or not. If they are already logged in the app takes them straight to the main vault page. If they are not logged in it takes them to the onboarding screens that introduce the app's features and then to the login page. There is also a loading indicator at the bottom of the screen that lets the user know something is happening in the background.

4.2.2 User Login Page

The login page is designed to be clean and not cluttered. At the top there is a back button that takes the user to the onboarding screens. Below that there is a heading that says "Welcome Back" and a small text that says "Sign in to access your vault" which is a nice touch.

The form has two input fields. The first one is for email and it has validation to check that the email is in the correct format. The second one is for password and it has a toggle button that lets the user show or hide the password as they type. Both fields have icons at the beginning which makes them look more professional. Below the password field there is a "Forgot password?" link that takes the user to a password reset page if they have forgotten their password.

The main sign in button is prominently displayed and when the user taps it the app calls the backend API to verify the credentials. If the login is successful the user is redirected to the main vault page. If it fails an error message is shown at the bottom of the screen. There is also a Google sign in option although it was implemented as a placeholder for future work. At the bottom there is a link for users who do not have an account yet to go to the signup page.

4.2.3 Embed Page

The embed page is the page where users go to hide their secret message inside an image. The page has a heading that says "Encode" with a subtitle that says "Hide secret data inside an image" so the user knows exactly what they are supposed to do on that page.

The first section is for selecting the cover image which is the image that will carry the hidden message. There is a large box with a dotted border and an icon in the middle that says "Tap to select cover image". When the user taps on it a bottom sheet appears giving them two options: to pick an image from the gallery or to take a new photo using the camera. After selecting an image the box changes to show a preview of the selected image with the filename displayed at the bottom left corner. There is also a button to change the image and a close button to remove it.

Below the image section there is the secret data section. This is where the user types the message they want to hide. It is a multiline text field that can take a lot of text. There is validation to make sure the user does not try to hide an empty message.

Below that there is the encryption password section. The user sets a password here that will be used to encrypt the message before it is hidden in the image. The password field also has a toggle to show or hide the password and validation to make sure the password is at least 4 characters long.

When the user taps the "Encrypt & Embed" button the app sends the image and the data to the backend where the encryption and embedding happens. During processing a progress indicator is shown with the message "Encrypting and embedding data" so the user knows something is happening. When it is successful a green success card is displayed showing the output filename and buttons to save or share the resulting stego image. There is also a button to encode another message.

4.2.4 Extract Page

The extract page is the reverse of the embed page. It is where users go to retrieve hidden messages from images that have been encoded using the VAULT system. The heading says "Decode" and the subtitle says "Extract hidden data from an image".

The first section is for selecting the stego image which is the image that contains the hidden message. It works the same way as the cover image selection on the embed page. The user can pick from gallery or take a photo with the camera.

Below that there is the decryption password field. The user enters the same password that was used when the message was hidden. Without the correct password the extraction will fail because the encrypted data cannot be decrypted.

After tapping the "Extract & Decrypt" button the app sends the image and password to the backend. During processing a progress indicator is shown saying "Extracting hidden data" and "Analyzing image for steganographic content". When successful the extracted message is displayed in a box with a "DECODED PAYLOAD" label. There is a copy button that copies the extracted text to the clipboard and a button to decode another image. If the extraction fails because of wrong password or a corrupted image an error message is shown.

4.2.5 History Page

The history page is actually called the vault home page in the application and it is where all the user's vault items are displayed. It is the main screen of the app that users see after logging in. The heading says "My Vault" with the subtitle "Your encrypted secrets".

At the top there is a search bar that allows users to search through their vault items by typing keywords. Below the search bar there are category filter chips labelled All, Chat, Credential, Password and Note. Each category has its own colour and icon. The user can tap on any of these chips to filter the items by that category. This is useful when the user has a lot of items and wants to find something specific quickly.

The main area displays the vault items in a grid layout with two columns. Each item is shown as a card with an icon that represents its category, the title of the item, and the date it was created. The cards have a nice animation where they fade in one after another when the page loads. If the user scrolls down more items are loaded automatically.

When there are no items in the vault an empty state is displayed with a shield icon and a message that says "Your Vault is Empty" with instructions to tap the button to add the first item. There is a floating action button at the bottom right labelled "Secure" that when tapped shows a bottom sheet with three options: New Vault Item, Encode Image, and Decode Image. This makes it easy for the user to quickly start any of the main actions from wherever they are in the vault.

4.2.6 Settings Page

The settings page is where users can customise their experience and manage their account. It has several sections arranged vertically starting with the appearance section.

In the appearance section there is a dark mode toggle with a switch. Since the app uses a dark theme by default this toggle allows users to switch between dark and light themes. The toggle has a nice animation when switched on and off.

The security section has options for changing password, two-factor authentication which is marked as coming soon, and session history which is also marked as coming soon. These future features were noted as areas for further development.

The connection section allows users to configure the server URL. There is a dialog that pops up when tapped where the user can enter the backend server address. This is useful during development when the backend might be running on different addresses but also allows for deployment flexibility.

The about section has a card with the VAULT logo and a description of what the application does. It also has feature chips that highlight AES-256 Encryption, LSB Steganography, Cloud Sync and Zero-Knowledge. Below that there is an app info card that shows the version number which is 1.0.0, the build number, the platform which is Flutter, and the licence.

At the bottom of the page there is a logout button. When tapped a confirmation dialog appears asking the user to confirm because once they log out they will need to sign in again to access their vault.

4.2.7 Cover Media Upload

The cover media upload functionality is central to how the application works because without an image to hide the message in the system cannot do anything. On the embed page the user can select an image either from their device gallery or by taking a new photo with the camera. The application uses the image_picker package in Flutter to handle this.

When the image is selected it is displayed as a preview so the user can see what image they have chosen. The filename is also shown. If the user is not satisfied with the image they can tap the change button to select a different one or tap the close button to remove it entirely.

After the user taps the encrypt and embed button the image is sent to the backend as part of a multipart form data request. On the backend side the image goes through several checks before it is accepted. The system checks that the image format is either PNG, BMP or TIFF because these are the formats that support lossless compression which is necessary for steganography to work properly. It also checks that the file size is not more than 10 megabytes and that the image dimensions are at least 64 by 64 pixels. If the image fails any of these checks an error is returned to the user.

Once the image passes validation the system calculates how much data can be hidden in that particular image based on the number of pixels. Each pixel has three colour channels red green and blue and we use one bit from each channel so the total capacity is about the number of pixels times three divided by eight in bytes.

4.2.8 Secret Message

The secret message handling follows a specific process to ensure security and reliability. When the user types their message on the embed page and taps the button the following happens in order.

First the message which is plain text is encrypted using AES-256-GCM. This is not just regular AES it is AES in Galois Counter Mode which provides both confidentiality and authenticity meaning it encrypts the data and also adds a tag that can detect if the data has been tampered with. The encryption process starts by deriving a key from the user supplied password using PBKDF2 with HMAC SHA256 and a randomly generated salt. The salt is 16 bytes long and the iteration count is 100000 which makes brute force attacks very difficult. Then a random 12 byte nonce is generated and the actual encryption happens. The final output is a base64url encoded string that contains the salt the nonce the ciphertext and the authentication tag all packaged together.

After encryption the encrypted payload is prepared for embedding into the image. The system adds a magic header that says "VAUL" which is four bytes that helps identify that the image contains VAULT hidden data. Then it adds a four byte length value that tells how long the payload is and then the actual payload. Finally a CRC32 checksum is calculated and appended at the end. This checksum is used during extraction to verify that the data has not been corrupted.

The whole thing is then converted into bits and each bit is written into the least significant bit of each colour channel of each pixel in the image. The LSB technique works by taking the last bit of each byte which represents the smallest colour value change and replacing it with a bit of the hidden data. The change is so small that the human eye cannot detect any difference in the image.

On the extraction side the process is reversed. The LSBs are read from all the pixels and reconstructed into bytes. The system looks for the VAUL magic header and if it is not found it means the image does not contain VAULT hidden data. If the header is found it reads the length and then extracts the payload. The CRC32 checksum is verified to make sure the data is intact. Then the base64url encoded string is decoded and the salt is extracted to rederive the encryption key from the password. The nonce and ciphertext are used to decrypt the data and the authentication tag is verified. Only if all these steps succeed is the original message returned to the user.

4.3 Functional Testing

Testing was carried out to make sure that all the core functions of the system work correctly. The testing was focused on three main areas: the encryption and decryption functionality, the steganography embedding and extraction, and the API endpoints that tie everything together.

For encryption testing we wrote tests to confirm that the key derivation function produces a 32 byte key and a 16 byte salt as expected. We also tested that using the same password with different salts produces different keys which is important for security. The encrypt and decrypt roundtrip was tested to make sure that data encrypted with a password can be successfully decrypted back to the original value using the same password. Different types of data were tested including empty strings, unicode characters, binary data, and very large payloads up to 100000 characters. We also tested that providing the wrong key during decryption correctly fails and that tampering with the encrypted payload is detected.

For steganography testing we tested the full embed and extract roundtrip. A test image was created and a payload was embedded into it and then extracted to confirm the extracted data matches the original. We tested with normal text payloads, empty payloads, binary payloads containing all 256 byte values, and large payloads of 10000 bytes. We also tested edge cases like trying to embed into an image that is too small which should raise an error, trying to embed a payload that is too large for the image, trying to extract from a clean image that has no hidden data which should raise an error, and trying to extract from a tampered image where some bytes were altered which should also raise an error because the CRC32 checksum would not match.

For the API testing we tested the complete flow of creating vault items, embedding data into an image through the API endpoint, extracting the data back, and verifying that wrong passwords are rejected. We also tested that unauthenticated requests to protected endpoints are rejected with a 401 status code.

4.4 Summary of Testing Outcomes

The test results were quite good overall. For the encryption module all 15 tests passed. The key derivation worked correctly producing different keys for different salts and consistent keys for the same salt. The encrypt decrypt roundtrip worked for all data types including empty strings which was important to check. Wrong keys were correctly rejected and tampered payloads were detected.

For the steganography module all 12 tests passed. The embed and extract roundtrip worked for normal data, empty data, binary data, and large data. The capacity calculation was accurate and the validation checks correctly rejected invalid inputs. The different payloads test confirmed that embedding different payloads into the same image produces different stego images which is important so that patterns cannot be easily identified.

For the API tests all 6 tests passed. The embed and extract roundtrip through the API worked end to end meaning the whole system from the API layer down to the encryption and steganography layers works correctly. Wrong password rejection was confirmed and capacity checking returned reasonable values.

4.5 Discussion of Results

The testing results show that the core objectives of the system have been achieved. The encryption module provides strong security using industry standard algorithms and the implementation correctly handles all the edge cases that were tested. The fact that the same password with different salts produces different keys is particularly important because it means that even if two users have the same password their encrypted data will look completely different.

The steganography module successfully hides data inside images without any noticeable visual change and the extraction process reliably retrieves the hidden data. The error handling for edge cases like images that are too small or payloads that are too large works correctly which ensures the system gives meaningful feedback to users rather than crashing or producing wrong results.

The API tests confirm that the system works as a complete application where a user can send an image and a message through the API and get back an image with the message hidden inside it and then send that image back and get the original message out. The wrong password test is particularly important because it validates that the encryption is doing its job of protecting the data from unauthorised access.

One thing we noticed during testing is that the processing time increases when the image is very large or the payload is very big. This is expected because the LSB technique works by processing every pixel of the image so more pixels means more processing time. For practical use this is not really a problem because most users will not be hiding extremely large amounts of data.

4.6 User Acceptance Consideration

When thinking about user acceptance we considered several factors that would determine whether someone would actually want to use this application. The first is ease of use. The interface was designed to be simple and straightforward. A user should be able to hide a message in less than a minute without needing to read a manual. The embed page has a clear flow: pick image, type message, set password, tap button. The extract page is similarly straightforward: pick image, enter password, tap button.

The second factor is security. Users need to trust that their data is actually secure. We used AES-256-GCM which is a standard used by governments and banks. The password is never stored anywhere on the server and without the password the encrypted data cannot be read even if someone has access to the stego image. This zero knowledge approach means that even the system administrators cannot read the hidden messages.

The third factor is reliability. The testing showed that the system can successfully hide and retrieve data under various conditions. The error messages are descriptive enough to help users understand what went wrong if something fails.

The fourth factor is performance. The system processes images quickly enough for practical use. Images that are a few megapixels in size are processed in a matter of seconds. The capacity calculation tells the user upfront how much data they can hide in a given image so they are not surprised if their message is too long.

4.7 System Strengths

The VAULT system has several strengths that are worth noting.

First the combination of encryption and steganography provides a strong two layer security approach. Even if someone detects that there is hidden data in an image which is already difficult to do they still cannot read it without the password because of the AES-256 encryption. This dual protection is the main strength of the system.

Second the use of standard and well tested cryptographic algorithms means that the security of the system is based on proven mathematics rather than untested custom algorithms. AES-256 and PBKDF2 are widely used and have been analysed by security experts around the world.

Third the system is implemented as a mobile application which makes it accessible and convenient. Users can hide and extract messages on their phones wherever they are. The Flutter framework also means the application can run on both Android and iOS from the same codebase.

Fourth the audit logging feature means that all embed and extract actions are recorded with timestamps IP addresses and user agent information. This provides accountability and can be useful for security monitoring.

Fifth the clean and modern user interface with dark theme is visually appealing and the animations make the application feel polished and professional. The category filtering and search functionality in the vault make it easy to manage multiple items.

Sixth the configurable server URL means the application can be used with different backend deployments which is useful for development testing and production environments.

Overall the VAULT system successfully achieves its goal of providing a secure and user friendly platform for hiding secret messages inside images using encryption and steganography.

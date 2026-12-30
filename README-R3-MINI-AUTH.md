Apply over the previously installed R3 mini landing fix. No backend changes.
Login -> original username/password form; Register and Continue as guest links.
Continue as guest -> OTP page directly; Login and Register links. OTP success returns to selected mini app; existing authorization still applies.
Register uses the existing R3 minimal OTP account registration flow.
No exploration sheets. Existing landing design and super app screen untouched.
Run flutter test --no-pub test/widget_test.dart and test/mwenyenyumba_access_service_test.dart separately.
Flutter runtime testing not performed in packaging environment.

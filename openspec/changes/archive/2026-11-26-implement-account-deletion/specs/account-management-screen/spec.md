## MODIFIED Requirements

### Requirement: Display Delete Account Button on Account Management Screen
The account management screen SHALL provide a "Delete Account" button that allows the user to initiate account deletion.

**Rationale:** Users need a discoverable, accessible way to remove their account from the system.

#### Scenario: Delete Account button is visible
**WHEN** the account management screen is displayed  
**THEN** a "Delete Account" button SHALL be present and visible to the user

### Requirement: Show Account Deletion Confirmation Popup
When the Delete Account button is pressed, the system SHALL show a confirmation popup with a clear warning that deletion is permanent and irreversible.

**Rationale:** Prevent accidental account deletion by requiring explicit user confirmation.

#### Scenario: Confirmation popup appears on button press
**GIVEN** the account management screen is displayed  
**WHEN** the user presses the "Delete Account" button  
**THEN** a confirmation popup SHALL appear  
**AND** the popup SHALL display text indicating the action is permanent and cannot be undone  
**AND** the popup SHALL provide "Yes" and "No" buttons

#### Scenario: Cancelling deletion returns to account management
**GIVEN** the deletion confirmation popup is visible  
**WHEN** the user presses the "No" button  
**THEN** the popup SHALL close  
**AND** the account management screen SHALL remain visible  
**AND** no deletion operation SHALL occur

### Requirement: Handle Account Deletion on Confirmation
When the user confirms account deletion by pressing "Yes" on the confirmation popup, the account management screen SHALL coordinate with UserDatabase to execute the full deletion workflow.

**Rationale:** Provide centralized UI coordination for the complete deletion process, including error handling and user feedback.

**Cross-reference:** Calls `UserDatabase.delete_account()` to execute the backend deletion steps.

#### Scenario: Deletion workflow initiates on Yes button
**GIVEN** the deletion confirmation popup is visible  
**WHEN** the user presses "Yes"  
**THEN** the account management screen SHALL call `UserDatabase.delete_account()`  
**AND** the Delete Account button SHALL be disabled during the operation  
**AND** the user SHALL receive visual feedback that deletion is in-progress

#### Scenario: Error displayed when deletion fails
**GIVEN** `UserDatabase.delete_account()` fails  
**WHEN** an error response is returned  
**THEN** an error dialog SHALL be shown to the user  
**AND** the error message SHALL explain the failure  
**AND** the Delete Account button SHALL be re-enabled  
**AND** the user SHALL remain on the account management screen

#### Scenario: Navigation occurs on successful deletion
**GIVEN** `UserDatabase.delete_account()` completes successfully  
**WHEN** the deletion process finishes  
**THEN** no additional action is needed by the screen  
**AND** UserDatabase SHALL handle navigation to the register/login screen

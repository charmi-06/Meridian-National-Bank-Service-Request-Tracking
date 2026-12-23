# Meridian National Bank: Branch Service Request Tracking

A Salesforce CRM app that records branch customer service requests and tracks each one against an SLA deadline.

## Data model
| Object | Purpose |
|---|---|
| `Customer__c` | Customer details |
| `Branch__c` | Branch details |
| `Request_Category__c` | Request type and SLA hours |
| `Service_Request__c` | The request (lookups to Customer, Branch, Category) |
| `Request_Update__c` | Update history (master-detail to request) |
| `Request_Participant__c` | Employees on a request (master-detail to request) |

## Workflow
This is the intended process. See Known issues for steps that do not yet work as designed.

```mermaid
flowchart TD
    A[Customer raises a request] --> B[Staff create a Service Request]
    B --> D[SLA deadline set from category]
    D --> C{Validation rules pass?}
    C -->|No| B
    C -->|Yes| E[Request saved]
    E --> F{High or Critical?}
    F -->|Yes| G[Route to Branch Service Team]
    F -->|No| H[Stays with owner]
    G --> I[Work on the request]
    H --> I
    I --> J{Past deadline and unresolved?}
    J -->|Yes| K[Escalate]
    J -->|No| L[Resolve with resolution date]
    K --> L
    L --> M[Close with resolution notes]
```

## Flows
| Flow | Type | Purpose | Status |
|---|---|---|---|
| Register Service Request | Screen | Captures a new request and creates it with status New | Active |
| Update Service Request | Screen | Changes the status of an existing request | Draft |
| Automatic Critical Request Escalation | Before save, create and update | Escalates Critical requests and records the reason | Active |
| Automatic Service Request Assignment | After save, create | Routes High and Critical requests to the Branch Service Team queue | Active |
| Automatic Service Request Closure | After save, create and update | Closes a request once it is Resolved | Active |
| SLA Breach Notification | After save with scheduled path | Checks for a breach at the SLA deadline | Active |

## Apex triggers
### SLA calculation: `ServiceRequestSLACalculationTrigger`
Sets the SLA deadline from the category hours on create, or when the category changes.

```apex
trigger ServiceRequestSLACalculationTrigger on Service_Request__c (before insert, before update) {
    Set<Id> categoryIds = new Set<Id>();

    for (Service_Request__c request : Trigger.new) {
        if (request.Request_Category__c != null &&
            (Trigger.isInsert ||
             request.Request_Category__c !=
             Trigger.oldMap.get(request.Id).Request_Category__c)) {

            categoryIds.add(request.Request_Category__c);
        }
    }

    if (categoryIds.isEmpty()) {
        return;
    }

    Map<Id, Request_Category__c> categories =
        new Map<Id, Request_Category__c>([
            SELECT Id, SLA_Hours__c
            FROM Request_Category__c
            WHERE Id IN :categoryIds
        ]);

    for (Service_Request__c request : Trigger.new) {

        if (request.Request_Category__c != null &&
            categories.containsKey(request.Request_Category__c) &&
            (Trigger.isInsert ||
             request.Request_Category__c !=
             Trigger.oldMap.get(request.Id).Request_Category__c)) {

            Decimal slaHours =
                categories.get(request.Request_Category__c).SLA_Hours__c;

            if (slaHours != null) {
                request.SLA_Deadline__c =
                    System.now().addSeconds((Integer)(slaHours * 3600));
            }
        }
    }
}
```

### Auto escalation: `ServiceRequestAutoEscalation`
Escalates an unresolved request that is past its deadline when the record is saved.

```apex
trigger ServiceRequestAutoEscalation on Service_Request__c (before insert, before update) {

    for (Service_Request__c request : Trigger.new) {

        Boolean isUnresolved =
            request.Request_Status__c != 'Resolved' &&
            request.Request_Status__c != 'Closed';

        if (request.SLA_Deadline__c != null &&
            request.SLA_Deadline__c < System.now() &&
            isUnresolved) {

            request.Escalated__c = true;

            if (String.isBlank(request.Escalation_Reason__c)) {
                request.Escalation_Reason__c =
                    'SLA deadline exceeded without resolution.';
            }
        }
    }
}
```

### Closure validation: `ServiceRequestClosureValidation`
Blocks closing a request without resolution notes.

```apex
trigger ServiceRequestClosureValidation on Service_Request__c (before update) {

    for (Service_Request__c request : Trigger.new) {

        Service_Request__c oldRequest = Trigger.oldMap.get(request.Id);

        if (request.Request_Status__c == 'Closed' &&
            oldRequest.Request_Status__c != 'Closed' &&
            String.isBlank(request.Resolution_Notes__c)) {

            request.addError(
                'Resolution Notes are required before closing a Service Request.'
            );
        }
    }
}
```

## Validation rules
- `Require_Request_Details`: Customer, Branch and Category are required.
- `Require_Escalation_Reason`: an escalated request needs a reason.
- `Require_Actual_Resolution_Date`: Resolved needs a resolution date.
- `Require_Resolution_Notes`: Closed needs resolution notes.
- `Validate_SLA_Deadline`: the deadline cannot be before creation.

## Security
Permission sets `Branch_Manager` and `Branch_Service_Executive`, Private org-wide defaults for the main objects, and field history on key request fields.

## Reports and dashboard
Service Request Summary Dashboard: requests by branch, requests by priority, escalated requests, SLA performance and branch workload.

## Testing
Three Apex test classes; overall code coverage 87%.

## Deploy
```bash
sf org login web --alias meridian
sf project deploy start --target-org meridian
sf apex run test --target-org meridian --code-coverage --result-format human
```
The queue members, the queue ID in the assignment flow, one record ID in the registration flow and the two tests that read existing data are specific to the original org. Update them before using a new one.

## Known issues
- Assignment flow changes the owner but does not save it.
- SLA breach flow's update step sets no field values.
- Register flow passes category names instead of record IDs, and its choice lists are mixed up.
- Closure flow overwrites entered resolution notes.
- Critical escalation flow replaces the escalation reason on every update.

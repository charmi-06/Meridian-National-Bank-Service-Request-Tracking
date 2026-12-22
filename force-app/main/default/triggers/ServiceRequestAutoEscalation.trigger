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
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
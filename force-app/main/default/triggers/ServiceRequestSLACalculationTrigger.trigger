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
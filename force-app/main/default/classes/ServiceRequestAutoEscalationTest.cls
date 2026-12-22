@isTest
private class ServiceRequestAutoEscalationTest {

    @isTest
    static void testOverdueRequestEscalation() {

        Customer__c customer = new Customer__c(
            Name = 'Test Customer'
        );
        insert customer;

        Branch__c branch = new Branch__c(
            Name = 'Test Branch'
        );
        insert branch;

        Request_Category__c category = new Request_Category__c(
            Name = 'Test Category',
            SLA_Hours__c = 24
        );
        insert category;

        Service_Request__c request = new Service_Request__c(
            Customer__c = customer.Id,
            Branch__c = branch.Id,
            Request_Category__c = category.Id,
            Priority__c = 'Medium',
            Request_Status__c = 'New',
            Request_Source__c = 'Branch Counter',
            Request_Description__c = 'Testing overdue escalation'
        );

        insert request;

        Test.setCreatedDate(
            request.Id,
            System.now().addDays(-3)
        );

        request.SLA_Deadline__c = System.now().addDays(-1);

        Test.startTest();
        update request;
        Test.stopTest();

        Service_Request__c result = [
            SELECT Escalated__c, Escalation_Reason__c
            FROM Service_Request__c
            WHERE Id = :request.Id
        ];

        System.assertEquals(true, result.Escalated__c);

        System.assert(
            result.Escalation_Reason__c.contains(
                'SLA deadline exceeded'
            )
        );
    }
}
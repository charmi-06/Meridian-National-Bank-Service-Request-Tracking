@isTest(SeeAllData=true)
private class ServiceRequestSLACalculationTest {

    @isTest
    static void testSLACalculation() {

        Customer__c customer = [
            SELECT Id FROM Customer__c LIMIT 1
        ];

        Branch__c branch = [
            SELECT Id FROM Branch__c LIMIT 1
        ];

        Request_Category__c category = new Request_Category__c(
            Name = 'Apex SLA Test Category',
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
            Request_Description__c = 'Testing SLA calculation'
        );

        Test.startTest();
        insert request;
        Test.stopTest();

        Service_Request__c savedRequest = [
            SELECT SLA_Deadline__c
            FROM Service_Request__c
            WHERE Id = :request.Id
        ];

        System.assertNotEquals(
            null,
            savedRequest.SLA_Deadline__c,
            'SLA Deadline should be calculated.'
        );

        System.assert(
            savedRequest.SLA_Deadline__c > System.now(),
            'SLA Deadline should be in the future.'
        );
    }
}
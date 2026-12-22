@isTest(SeeAllData=true)
private class ServiceRequestClosureValidationTest {

    @isTest
    static void testClosureWithoutNotes() {

        Customer__c customer = [
            SELECT Id FROM Customer__c LIMIT 1
        ];

        Branch__c branch = [
            SELECT Id FROM Branch__c LIMIT 1
        ];

        Request_Category__c category = [
            SELECT Id FROM Request_Category__c LIMIT 1
        ];

        Service_Request__c request = new Service_Request__c(
            Customer__c = customer.Id,
            Branch__c = branch.Id,
            Request_Category__c = category.Id,
            Priority__c = 'Medium',
            Request_Status__c = 'New',
            Request_Source__c = 'Branch Counter',
            Request_Description__c = 'Testing closure validation'
        );
        insert request;

        request.Request_Status__c = 'Closed';
        request.Resolution_Notes__c = null;

        Test.startTest();

        try {
            update request;
            System.assert(false, 'Closure without notes should fail.');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Resolution Notes are required'),
                'Expected closure validation error.'
            );
        }

        Test.stopTest();
    }

    @isTest
    static void testClosureWithNotes() {

        Customer__c customer = [
            SELECT Id FROM Customer__c LIMIT 1
        ];

        Branch__c branch = [
            SELECT Id FROM Branch__c LIMIT 1
        ];

        Request_Category__c category = [
            SELECT Id FROM Request_Category__c LIMIT 1
        ];

        Service_Request__c request = new Service_Request__c(
            Customer__c = customer.Id,
            Branch__c = branch.Id,
            Request_Category__c = category.Id,
            Priority__c = 'Medium',
            Request_Status__c = 'New',
            Request_Source__c = 'Branch Counter',
            Request_Description__c = 'Testing successful closure'
        );
        insert request;

        request.Request_Status__c = 'Closed';
        request.Resolution_Notes__c = 'Customer request completed.';

        Test.startTest();
        update request;
        Test.stopTest();

        System.assertEquals(
            'Closed',
            [SELECT Request_Status__c FROM Service_Request__c
             WHERE Id = :request.Id].Request_Status__c
        );
    }
}
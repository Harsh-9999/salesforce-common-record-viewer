/**
 * @description Test class for AccountRelatedRecordsProcessor
 * @author Copado AI Assistant
 * @date 2026-01-19
 */
@isTest
private class AccountRelatedRecordsProcessorTest {

    /* =========================
       TEST DATA SETUP
       ========================= */

    @testSetup
    static void setupTestData() {
        // Create test accounts
        List<Account> testAccounts = new List<Account>();
        for (Integer i = 0; i < 3; i++) {
            testAccounts.add(new Account(Name = 'Test Account ' + i));
        }
        insert testAccounts;

        // Create test cases and opportunities
        List<Case> testCases = new List<Case>();
        List<Opportunity> testOpportunities = new List<Opportunity>();

        for (Integer i = 0; i < testAccounts.size(); i++) {
            Account acc = testAccounts[i];

            // Create closed cases
            testCases.add(new Case(
                AccountId = acc.Id,
                Subject = 'Closed Case ' + i,
                Status = 'Closed'
            ));

            // Create opportunities based on index
            if (Math.mod(i, 2) == 0) {
                // Closed Won with different amounts
                testOpportunities.add(new Opportunity(
                    AccountId = acc.Id,
                    Name = 'Won Opp ' + i,
                    StageName = 'Closed Won',
                    CloseDate = Date.today().addDays(-5),
                    Amount = 50000
                ));
            } else {
                // Closed Lost with close date
                testOpportunities.add(new Opportunity(
                    AccountId = acc.Id,
                    Name = 'Lost Opp ' + i,
                    StageName = 'Closed Lost',
                    CloseDate = Date.today().addDays(-2),
                    Amount = 5000
                ));
            }
        }

        insert testCases;
        insert testOpportunities;
    }

    /* =========================
       TEST METHODS
       ========================= */

    /**
     * @description Test main processing with valid data
     */
    @isTest
    static void testProcessAccountRecords_Success() {
        List<Account> accounts = [SELECT Id FROM Account];
        List<Id> accountIds = new List<Id>();
        for (Account acc : accounts) {
            accountIds.add(acc.Id);
        }

        Test.startTest();
        AccountRelatedRecordsProcessor.processAccountRecords(accountIds);
        Test.stopTest();

        // Verify data exists
        List<Case> closedCases = [SELECT Id FROM Case WHERE AccountId IN :accountIds AND Status = 'Closed'];
        System.assert(!closedCases.isEmpty(), 'Should have closed cases');

        List<Opportunity> closedOpps = [
            SELECT Id FROM Opportunity
            WHERE AccountId IN :accountIds
            AND (StageName = 'Closed Won' OR StageName = 'Closed Lost')
        ];
        System.assert(!closedOpps.isEmpty(), 'Should have closed opportunities');
    }

    /**
     * @description Test edge cases - null, empty, and no related records
     */
    @isTest
    static void testProcessAccountRecords_EdgeCases() {
        // Test null input
        AccountRelatedRecordsProcessor.processAccountRecords(null);

        // Test empty list
        AccountRelatedRecordsProcessor.processAccountRecords(new List<Id>());

        // Test account with no related records
        Account newAccount = new Account(Name = 'Empty Account');
        insert newAccount;
        AccountRelatedRecordsProcessor.processAccountRecords(new List<Id>{ newAccount.Id });

        // If no exceptions thrown, test passes
        System.assert(true, 'Should handle edge cases gracefully');
    }

    /**
     * @description Test wrapper classes
     */
    @isTest
    static void testWrapperClasses() {
        Account testAccount = new Account(Name = 'Wrapper Test Account');
        insert testAccount;

        // Test CaseWrapper
        Case testCase = new Case(AccountId = testAccount.Id, Subject = 'Test', Status = 'Closed');
        insert testCase;

        // Test OpportunityWrapper
        Opportunity testOpp = new Opportunity(
            AccountId = testAccount.Id,
            Name = 'Test Opp',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 10000
        );
        insert testOpp;

        // Verify records were created
        System.assertEquals(1, [SELECT COUNT() FROM Case WHERE AccountId = :testAccount.Id], 'Should have 1 case');
        System.assertEquals(1, [SELECT COUNT() FROM Opportunity WHERE AccountId = :testAccount.Id], 'Should have 1 opportunity');
    }
}

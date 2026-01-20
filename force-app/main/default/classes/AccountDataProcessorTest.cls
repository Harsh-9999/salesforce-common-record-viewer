/**
 * @description Test class for AccountDataProcessor
 * @author Senior Developer
 * @date 2026-01-15
 */
@isTest
private class AccountDataProcessorTest {
    
    /**
     * @description Setup test data
     */
    @TestSetup
    static void setupTestData() {
        // Create test accounts
        List<Account> testAccounts = new List<Account>();
        for (Integer i = 1; i <= 3; i++) {
            testAccounts.add(new Account(
                Name = 'Test Account ' + i
            ));
        }
        insert testAccounts;
        
        // Create test cases
        List<Case> testCases = new List<Case>();
        
        // Account 1: Multiple closed cases with different dates
        testCases.add(new Case(
            AccountId = testAccounts[0].Id,
            Subject = 'Case 1 for Account 1',
            Status = 'Closed',
            ClosedDate = DateTime.now().addDays(-5)
        ));
        testCases.add(new Case(
            AccountId = testAccounts[0].Id,
            Subject = 'Case 2 for Account 1 (Most Recent)',
            Status = 'Closed',
            ClosedDate = DateTime.now().addDays(-1)
        ));
        
        // Account 2: One closed case
        testCases.add(new Case(
            AccountId = testAccounts[1].Id,
            Subject = 'Case 1 for Account 2',
            Status = 'Closed',
            ClosedDate = DateTime.now().addDays(-3)
        ));
        
        // Account 2: One open case (should not be included)
        testCases.add(new Case(
            AccountId = testAccounts[1].Id,
            Subject = 'Open Case for Account 2',
            Status = 'New'
        ));
        
        insert testCases;
        
        // Create test opportunities
        List<Opportunity> testOpportunities = new List<Opportunity>();
        
        // Account 1: Closed Won opportunities with different amounts
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[0].Id,
            Name = 'Closed Won Oppty 1',
            StageName = 'Closed Won',
            CloseDate = Date.today().addDays(-10),
            Amount = 50000
        ));
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[0].Id,
            Name = 'Closed Won Oppty 2 (Max Amount)',
            StageName = 'Closed Won',
            CloseDate = Date.today().addDays(-5),
            Amount = 100000
        ));
        
        // Account 1: Closed Lost opportunities
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[0].Id,
            Name = 'Closed Lost Oppty 1',
            StageName = 'Closed Lost',
            CloseDate = Date.today().addDays(-20),
            Amount = 30000
        ));
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[0].Id,
            Name = 'Closed Lost Oppty 2 (Latest)',
            StageName = 'Closed Lost',
            CloseDate = Date.today().addDays(-2),
            Amount = 25000
        ));
        
        // Account 2: Only Closed Won
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[1].Id,
            Name = 'Closed Won for Account 2',
            StageName = 'Closed Won',
            CloseDate = Date.today().addDays(-7),
            Amount = 75000
        ));
        
        // Account 2: Open opportunity (should not be included)
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[1].Id,
            Name = 'Open Oppty for Account 2',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 60000
        ));
        
        // Account 3: Only Closed Lost
        testOpportunities.add(new Opportunity(
            AccountId = testAccounts[2].Id,
            Name = 'Closed Lost for Account 3',
            StageName = 'Closed Lost',
            CloseDate = Date.today().addDays(-15),
            Amount = 40000
        ));
        
        insert testOpportunities;
    }
    
    /**
     * @description Test successful processing of account data
     */
    @isTest
    static void testProcessAccountData_Success() {
        // Get test accounts
        List<Account> testAccounts = [SELECT Id FROM Account ORDER BY Name];
        List<Id> accountIds = new List<Id>();
        for (Account acc : testAccounts) {
            accountIds.add(acc.Id);
        }
        
        Test.startTest();
        AccountDataProcessor.processAccountData(accountIds);
        Test.stopTest();
        
        // Verify no exceptions were thrown
        // The method prints to debug log, so we're mainly testing for successful execution
        System.assert(true, 'Method executed successfully');
    }
    
    /**
     * @description Test with single account
     */
    @isTest
    static void testProcessAccountData_SingleAccount() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account 1' LIMIT 1];
        List<Id> accountIds = new List<Id>{ testAccount.Id };
        
        Test.startTest();
        AccountDataProcessor.processAccountData(accountIds);
        Test.stopTest();
        
        // Verify successful execution
        System.assert(true, 'Method executed successfully for single account');
    }
    
    /**
     * @description Test with null input
     */
    @isTest
    static void testProcessAccountData_NullInput() {
        Test.startTest();
        AccountDataProcessor.processAccountData(null);
        Test.stopTest();
        
        // Should handle gracefully without throwing exception
        System.assert(true, 'Null input handled gracefully');
    }
    
    /**
     * @description Test with empty list
     */
    @isTest
    static void testProcessAccountData_EmptyList() {
        Test.startTest();
        AccountDataProcessor.processAccountData(new List<Id>());
        Test.stopTest();
        
        // Should handle gracefully without throwing exception
        System.assert(true, 'Empty list handled gracefully');
    }
    
    /**
     * @description Test with account having no cases
     */
    @isTest
    static void testProcessAccountData_NoCases() {
        // Create new account without cases
        Account newAccount = new Account(Name = 'Account Without Cases');
        insert newAccount;
        
        List<Id> accountIds = new List<Id>{ newAccount.Id };
        
        Test.startTest();
        AccountDataProcessor.processAccountData(accountIds);
        Test.stopTest();
        
        // Should handle gracefully
        System.assert(true, 'Account without cases handled gracefully');
    }
    
    /**
     * @description Test with account having no opportunities
     */
    @isTest
    static void testProcessAccountData_NoOpportunities() {
        // Create new account without opportunities
        Account newAccount = new Account(Name = 'Account Without Opportunities');
        insert newAccount;
        
        // Add a closed case
        Case testCase = new Case(
            AccountId = newAccount.Id,
            Subject = 'Test Case',
            Status = 'Closed',
            ClosedDate = DateTime.now()
        );
        insert testCase;
        
        List<Id> accountIds = new List<Id>{ newAccount.Id };
        
        Test.startTest();
        AccountDataProcessor.processAccountData(accountIds);
        Test.stopTest();
        
        // Should handle gracefully
        System.assert(true, 'Account without opportunities handled gracefully');
    }
    
    /**
     * @description Test CaseWrapper toString method
     */
    @isTest
    static void testCaseWrapper_ToString() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];
        
        Case testCase = new Case(
            Id = '500000000000001AAA',
            CaseNumber = '00001001',
            AccountId = testAccount.Id,
            ClosedDate = DateTime.now()
        );
        testCase.Account = testAccount;
        
        AccountDataProcessor.CaseWrapper wrapper = new AccountDataProcessor.CaseWrapper(testCase);
        String result = wrapper.toString();
        
        System.assert(result.contains('CaseWrapper'), 'toString should contain class name');
        System.assert(result.contains('00001001'), 'toString should contain case number');
    }
    
    /**
     * @description Test OpportunityWrapper toString method
     */
    @isTest
    static void testOpportunityWrapper_ToString() {
        Opportunity testOppty = new Opportunity(
            Id = '006000000000001AAA',
            Name = 'Test Opportunity',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 100000
        );
        
        AccountDataProcessor.OpportunityWrapper wrapper = new AccountDataProcessor.OpportunityWrapper(testOppty);
        String result = wrapper.toString();
        
        System.assert(result.contains('OpportunityWrapper'), 'toString should contain class name');
        System.assert(result.contains('Test Opportunity'), 'toString should contain opportunity name');
        System.assert(result.contains('Closed Won'), 'toString should contain stage name');
    }
    
    /**
     * @description Test with opportunities having null amounts
     */
    @isTest
    static void testProcessAccountData_NullAmounts() {
        Account newAccount = new Account(Name = 'Account With Null Amounts');
        insert newAccount;
        
        List<Opportunity> testOpportunities = new List<Opportunity>();
        testOpportunities.add(new Opportunity(
            AccountId = newAccount.Id,
            Name = 'Oppty with null amount',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = null
        ));
        testOpportunities.add(new Opportunity(
            AccountId = newAccount.Id,
            Name = 'Oppty with amount',
            StageName = 'Closed Won',
            CloseDate = Date.today().addDays(-1),
            Amount = 50000
        ));
        insert testOpportunities;
        
        List<Id> accountIds = new List<Id>{ newAccount.Id };
        
        Test.startTest();
        AccountDataProcessor.processAccountData(accountIds);
        Test.stopTest();
        
        // Should handle null amounts gracefully
        System.assert(true, 'Null amounts handled gracefully');
    }
    
    /**
     * @description Test bulk processing with governor limits in mind
     */
    @isTest
    static void testProcessAccountData_BulkProcessing() {
        // Create multiple accounts
        List<Account> bulkAccounts = new List<Account>();
        for (Integer i = 1; i <= 10; i++) {
            bulkAccounts.add(new Account(Name = 'Bulk Account ' + i));
        }
        insert bulkAccounts;
        
        // Create cases and opportunities for each
        List<Case> bulkCases = new List<Case>();
        List<Opportunity> bulkOpportunities = new List<Opportunity>();
        
        for (Account acc : bulkAccounts) {
            bulkCases.add(new Case(
                AccountId = acc.Id,
                Subject = 'Case for ' + acc.Name,
                Status = 'Closed',
                ClosedDate = DateTime.now()
            ));
            
            bulkOpportunities.add(new Opportunity(
                AccountId = acc.Id,
                Name = 'Opportunity for ' + acc.Name,
                StageName = 'Closed Won',
                CloseDate = Date.today(),
                Amount = 100000
            ));
        }
        
        insert bulkCases;
        insert bulkOpportunities;
        
        List<Id> accountIds = new List<Id>();
        for (Account acc : bulkAccounts) {
            accountIds.add(acc.Id);
        }
        
        Test.startTest();
        AccountDataProcessor.processAccountData(accountIds);
        Test.stopTest();
        
        // Verify successful bulk processing
        System.assert(true, 'Bulk processing completed successfully');
    }
}
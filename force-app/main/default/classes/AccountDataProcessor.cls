/**
 * @description Processes account data to retrieve and organize related Cases and Opportunities
 *              based on specific business criteria
 * @author Senior Developer
 * @date 2026-01-15
 */
public with sharing class AccountDataProcessor {
    
    /**
     * @description Wrapper class for Case information
     */
    public class CaseWrapper {
        public Id caseId { get; set; }
        public String caseNumber { get; set; }
        public DateTime latestClosedDate { get; set; }
        public String accountName { get; set; }
        public Id accountId { get; set; }
        
        public CaseWrapper(Case caseRecord) {
            this.caseId = caseRecord.Id;
            this.caseNumber = caseRecord.CaseNumber;
            this.latestClosedDate = caseRecord.ClosedDate;
            this.accountName = caseRecord.Account?.Name;
            this.accountId = caseRecord.AccountId;
        }
        
        @Override
        public String toString() {
            return String.format(
                'CaseWrapper[caseId={0}, caseNumber={1}, latestClosedDate={2}, accountName={3}, accountId={4}]',
                new List<String>{
                    String.valueOf(caseId),
                    caseNumber,
                    String.valueOf(latestClosedDate),
                    accountName,
                    String.valueOf(accountId)
                }
            );
        }
    }
    
    /**
     * @description Wrapper class for Opportunity information
     */
    public class OpportunityWrapper {
        public Id opportunityId { get; set; }
        public String opportunityName { get; set; }
        public DateTime latestClosedDate { get; set; }
        public Decimal amount { get; set; }
        public String stageName { get; set; }
        
        public OpportunityWrapper(Opportunity oppty) {
            this.opportunityId = oppty.Id;
            this.opportunityName = oppty.Name;
            this.latestClosedDate = oppty.CloseDate != null ? 
                DateTime.newInstance(oppty.CloseDate.year(), oppty.CloseDate.month(), oppty.CloseDate.day()) : null;
            this.amount = oppty.Amount;
            this.stageName = oppty.StageName;
        }
        
        @Override
        public String toString() {
            return String.format(
                'OpportunityWrapper[opportunityId={0}, opportunityName={1}, latestClosedDate={2}, amount={3}, stageName={4}]',
                new List<String>{
                    String.valueOf(opportunityId),
                    opportunityName,
                    String.valueOf(latestClosedDate),
                    String.valueOf(amount),
                    stageName
                }
            );
        }
    }
    
    /**
     * @description Main processing method that takes a list of Account IDs and processes
     *              related Cases and Opportunities according to business rules
     * @param accountIds List of Account IDs to process
     */
    public static void processAccountData(List<Id> accountIds) {
        // Input validation
        if (accountIds == null || accountIds.isEmpty()) {
            System.debug(LoggingLevel.WARN, 'No Account IDs provided for processing');
            return;
        }
        
        try {
            // Process Cases
            List<CaseWrapper> caseWrappers = processClosedCases(accountIds);
            
            // Process Opportunities
            List<OpportunityWrapper> opportunityWrappers = processOpportunities(accountIds);
            
            // Print results
            printResults(caseWrappers, opportunityWrappers);
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error processing account data: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        }
    }
    
    /**
     * @description Processes closed cases for the given accounts
     * @param accountIds List of Account IDs
     * @return List of CaseWrapper objects containing the most recently closed case per account
     */
    private static List<CaseWrapper> processClosedCases(List<Id> accountIds) {
        List<CaseWrapper> caseWrappers = new List<CaseWrapper>();
        
        // Query all closed cases for the accounts, ordered by ClosedDate descending
        List<Case> closedCases = [
            SELECT Id, CaseNumber, ClosedDate, AccountId, Account.Name
            FROM Case
            WHERE AccountId IN :accountIds
            AND Status = 'Closed'
            AND ClosedDate != null
            ORDER BY AccountId, ClosedDate DESC
        ];
        
        if (closedCases.isEmpty()) {
            System.debug(LoggingLevel.INFO, 'No closed cases found for the provided accounts');
            return caseWrappers;
        }
        
        // Get the most recently closed case per account
        Map<Id, Case> accountToLatestCaseMap = new Map<Id, Case>();
        for (Case caseRecord : closedCases) {
            if (!accountToLatestCaseMap.containsKey(caseRecord.AccountId)) {
                accountToLatestCaseMap.put(caseRecord.AccountId, caseRecord);
            }
        }
        
        // Create wrapper objects
        for (Case latestCase : accountToLatestCaseMap.values()) {
            caseWrappers.add(new CaseWrapper(latestCase));
        }
        
        return caseWrappers;
    }
    
    /**
     * @description Processes opportunities for the given accounts based on stage criteria
     * @param accountIds List of Account IDs
     * @return List of OpportunityWrapper objects
     */
    private static List<OpportunityWrapper> processOpportunities(List<Id> accountIds) {
        List<OpportunityWrapper> opportunityWrappers = new List<OpportunityWrapper>();
        
        // Query all relevant opportunities
        List<Opportunity> opportunities = [
            SELECT Id, Name, StageName, Amount, CloseDate, AccountId
            FROM Opportunity
            WHERE AccountId IN :accountIds
            AND (StageName = 'Closed Won' OR StageName = 'Closed Lost')
            ORDER BY AccountId, Amount DESC NULLS LAST, CloseDate DESC
        ];
        
        if (opportunities.isEmpty()) {
            System.debug(LoggingLevel.INFO, 'No closed opportunities found for the provided accounts');
            return opportunityWrappers;
        }
        
        // Process opportunities per account
        Map<Id, List<Opportunity>> accountToOpportunitiesMap = new Map<Id, List<Opportunity>>();
        for (Opportunity oppty : opportunities) {
            if (!accountToOpportunitiesMap.containsKey(oppty.AccountId)) {
                accountToOpportunitiesMap.put(oppty.AccountId, new List<Opportunity>());
            }
            accountToOpportunitiesMap.get(oppty.AccountId).add(oppty);
        }
        
        // Apply business logic for each account
        for (Id accountId : accountToOpportunitiesMap.keySet()) {
            List<Opportunity> accountOpportunities = accountToOpportunitiesMap.get(accountId);
            
            // Separate by stage
            List<Opportunity> closedWonOpportunities = new List<Opportunity>();
            List<Opportunity> closedLostOpportunities = new List<Opportunity>();
            
            for (Opportunity oppty : accountOpportunities) {
                if (oppty.StageName == 'Closed Won') {
                    closedWonOpportunities.add(oppty);
                } else if (oppty.StageName == 'Closed Lost') {
                    closedLostOpportunities.add(oppty);
                }
            }
            
            // For Closed Won: Get the one with maximum Amount
            if (!closedWonOpportunities.isEmpty()) {
                Opportunity maxAmountOppty = closedWonOpportunities[0];
                for (Opportunity oppty : closedWonOpportunities) {
                    if (oppty.Amount != null && 
                        (maxAmountOppty.Amount == null || oppty.Amount > maxAmountOppty.Amount)) {
                        maxAmountOppty = oppty;
                    }
                }
                opportunityWrappers.add(new OpportunityWrapper(maxAmountOppty));
            }
            
            // For Closed Lost: Get the one with latest ClosedDate
            if (!closedLostOpportunities.isEmpty()) {
                Opportunity latestClosedLostOppty = closedLostOpportunities[0];
                for (Opportunity oppty : closedLostOpportunities) {
                    if (oppty.CloseDate != null && 
                        (latestClosedLostOppty.CloseDate == null || oppty.CloseDate > latestClosedLostOppty.CloseDate)) {
                        latestClosedLostOppty = oppty;
                    }
                }
                opportunityWrappers.add(new OpportunityWrapper(latestClosedLostOppty));
            }
        }
        
        return opportunityWrappers;
    }
    
    /**
     * @description Prints the results to the debug log
     * @param caseWrappers List of processed case wrappers
     * @param opportunityWrappers List of processed opportunity wrappers
     */
    private static void printResults(List<CaseWrapper> caseWrappers, List<OpportunityWrapper> opportunityWrappers) {
        System.debug('==================== CASE RESULTS ====================');
        if (caseWrappers.isEmpty()) {
            System.debug('No cases found');
        } else {
            for (CaseWrapper cw : caseWrappers) {
                System.debug(cw);
            }
        }
        
        System.debug('\n==================== OPPORTUNITY RESULTS ====================');
        if (opportunityWrappers.isEmpty()) {
            System.debug('No opportunities found');
        } else {
            for (OpportunityWrapper ow : opportunityWrappers) {
                System.debug(ow);
            }
        }
        System.debug('==========================================================');
    }
}
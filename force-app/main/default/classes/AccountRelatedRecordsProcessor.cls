/**
 * @description Service class to process Account-related Cases and Opportunities
 * @author Copado AI Assistant
 * @date 2026-01-19
 */
public with sharing class AccountRelatedRecordsProcessor {

    /* 
       WRAPPER CLASSES
        */

    /**
     * @description Wrapper for Case records with relevant fields
     */
    public class CaseWrapper {
        public Id caseId;
        public String caseNumber;
        public Id accountId;
        public String accountName;
        public Date latestClosedDate;
    }

    /**
     * @description Wrapper for Opportunity records with relevant fields
     */
    public class OpportunityWrapper {
        public Id opportunityId;
        public String opportunityName;
        public String stageName;
        public Decimal amount;
        public Date closeDate;
    }

    /* =========================
       MAIN METHOD
       ========================= */

    /**
     * @description Main entry point - processes accounts to find latest cases and qualified opportunities
     * @param accountIds List of Account IDs to process
     */
    public static void processAccountRecords(List<Id> accountIds) {

        if (accountIds == null || accountIds.isEmpty()) {
            System.debug('No Account IDs provided');
            return;
        }

        /* =========================
           FETCH LATEST CLOSED CASE PER ACCOUNT
           ========================= */

        Map<Id, CaseWrapper> accountToCaseMap = new Map<Id, CaseWrapper>();

        List<Case> cases = [
            SELECT Id, CaseNumber, AccountId, Account.Name, ClosedDate
            FROM Case
            WHERE AccountId IN :accountIds
            AND Status = 'Closed'
            AND ClosedDate != null
            ORDER BY AccountId, ClosedDate DESC
            LIMIT 10000
        ];

        for (Case c : cases) {
            if (!accountToCaseMap.containsKey(c.AccountId)) {
                accountToCaseMap.put(c.AccountId, createCaseWrapper(c));
            }
        }

        /* =========================
           FETCH QUALIFIED OPPORTUNITIES
           ========================= */

        Map<Id, OpportunityWrapper> accountToOpportunityMap = new Map<Id, OpportunityWrapper>();

        // First: Get Closed Won opportunities (by highest amount)
        List<Opportunity> closedWonOpps = [
            SELECT Id, Name, AccountId, StageName, Amount, CloseDate
            FROM Opportunity
            WHERE AccountId IN :accountIds
            AND StageName = 'Closed Won'
            AND Amount != null
            ORDER BY AccountId, Amount DESC
            LIMIT 10000
        ];

        for (Opportunity opp : closedWonOpps) {
            if (!accountToOpportunityMap.containsKey(opp.AccountId)) {
                accountToOpportunityMap.put(
                    opp.AccountId,
                    createOpportunityWrapper(opp)
                );
            }
        }

        // Second: Get Closed Lost opportunities (by latest close date) - only if no Closed Won exists
        List<Opportunity> closedLostOpps = [
            SELECT Id, Name, AccountId, StageName, Amount, CloseDate
            FROM Opportunity
            WHERE AccountId IN :accountIds
            AND StageName = 'Closed Lost'
            AND CloseDate != null
            ORDER BY AccountId, CloseDate DESC
            LIMIT 10000
        ];

        for (Opportunity opp : closedLostOpps) {
            if (!accountToOpportunityMap.containsKey(opp.AccountId)) {
                accountToOpportunityMap.put(
                    opp.AccountId,
                    createOpportunityWrapper(opp)
                );
            }
        }

        /* =========================
           DEBUG OUTPUT
           ========================= */

        System.debug('----- LATEST CLOSED CASES -----');
        if (!accountToCaseMap.isEmpty()) {
            for (CaseWrapper cw : accountToCaseMap.values()) {
                System.debug('Case: ' + cw.caseId + ' | Number: ' + cw.caseNumber + 
                           ' | Closed: ' + cw.latestClosedDate + 
                           ' | Account: ' + cw.accountName + ' (' + cw.accountId + ')');
            }
        } else {
            System.debug('No recently closed cases found');
        }

        System.debug('----- QUALIFIED OPPORTUNITIES -----');
        if (!accountToOpportunityMap.isEmpty()) {
            for (OpportunityWrapper ow : accountToOpportunityMap.values()) {
                System.debug('Opportunity: ' + ow.opportunityId + ' | Name: ' + ow.opportunityName + 
                          ' | Close Date: ' + ow.closeDate );
            }
        } else {
            System.debug('No qualified opportunities found');
        }
    }

    /* =========================
       HELPER METHODS
       ========================= */

    /**
     * @description Creates a CaseWrapper from a Case record
     * @param c Case record
     * @return CaseWrapper instance
     */
    private static CaseWrapper createCaseWrapper(Case c) {
        CaseWrapper cw = new CaseWrapper();
        cw.caseId = c.Id;
        cw.caseNumber = c.CaseNumber;
        cw.accountId = c.AccountId;
        cw.accountName = c.Account.Name;
        cw.latestClosedDate = c.ClosedDate != null ? c.ClosedDate.date() : null;
        return cw;
    }

    /**
     * @description Creates an OpportunityWrapper from an Opportunity record
     * @param opp Opportunity record
     * @return OpportunityWrapper instance
     */
    private static OpportunityWrapper createOpportunityWrapper(Opportunity opp) {
        OpportunityWrapper ow = new OpportunityWrapper();
        ow.opportunityId = opp.Id;
        ow.opportunityName = opp.Name;
        ow.stageName = opp.StageName;
        ow.amount = opp.Amount;
        ow.closeDate = opp.CloseDate;
        return ow;
    }
}

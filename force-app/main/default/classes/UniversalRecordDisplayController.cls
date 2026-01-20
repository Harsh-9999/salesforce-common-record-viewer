public with sharing class UniversalRecordDisplayController {

    /* =========================================================
       ENTRY POINT
       ========================================================= */
    @AuraEnabled(cacheable=true)
    public static RecordDisplayWrapper getRecordDetails(Id recordId) {

        // Defensive null check
        if (recordId == null) {
            throw new AuraHandledException('Record Id is required');
        }

        try {
            String objectType = recordId.getSObjectType().getDescribe().getName();
            RecordDisplayWrapper wrapper;

            if (objectType == 'Account') {
                wrapper = getAccountDetails(recordId);
            }
            else if (objectType == 'Contact') {
                wrapper = getContactDetails(recordId);
            }
            else if (objectType == 'Opportunity') {
                wrapper = getOpportunityDetails(recordId);
            }
            else {
                throw new AuraHandledException('Unsupported object type');
            }

            // Always set context for LWC
            wrapper.objectType = objectType;
            wrapper.objectApiName = objectType;

            return wrapper;
        }
       
        catch (AuraHandledException e) {
            throw e;
        }
        
        catch (Exception e) {
            throw new AuraHandledException(
                'Unable to load record details.'
            );
        }
    }

    /* =========================================================
       ACCOUNT LOGIC
       ========================================================= */
    private static RecordDisplayWrapper getAccountDetails(Id accountId) {

        RecordDisplayWrapper wrapper = new RecordDisplayWrapper();

        List<Contact> contacts = [
            SELECT Id, Name, Email, Phone, Title, Department, LastModifiedDate
            FROM Contact
            WHERE AccountId = :accountId
            WITH SECURITY_ENFORCED
            ORDER BY LastModifiedDate DESC
        ];

        wrapper.contacts = contacts;
        wrapper.contactCount = contacts.size();

        return wrapper;
    }

    /* =========================================================
       CONTACT LOGIC
       ========================================================= */
    private static RecordDisplayWrapper getContactDetails(Id contactId) {

        RecordDisplayWrapper wrapper = new RecordDisplayWrapper();

        Contact con = [
            SELECT Id, Name, Email, Phone, Title, Department, AccountId
            FROM Contact
            WHERE Id = :contactId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        // Related Account context (can be null)
        wrapper.accountId = con.AccountId;

        // Contact fields (Contact record-view-form)
        wrapper.contactFields = new List<FieldWrapper>{
            new FieldWrapper('Name'),
            new FieldWrapper('Email'),
            new FieldWrapper('Phone'),
            new FieldWrapper('Title'),
            new FieldWrapper('Department')
        };

        // Account fields (Account record-view-form)
        wrapper.accountFields = new List<FieldWrapper>{
            new FieldWrapper('Name'),
            new FieldWrapper('Industry'),
            new FieldWrapper('Type'),
            new FieldWrapper('Phone'),
            new FieldWrapper('Website')
        };

        return wrapper;
    }

    /* =========================================================
       OPPORTUNITY LOGIC
       ========================================================= */
    private static RecordDisplayWrapper getOpportunityDetails(Id opportunityId) {

        RecordDisplayWrapper wrapper = new RecordDisplayWrapper();

        Opportunity opp = [
            SELECT Id, Name, StageName, Amount, CloseDate, Type
            FROM Opportunity
            WHERE Id = :opportunityId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (opp.StageName == 'Closed Won') {
            wrapper.isValid = true;
            wrapper.opportunityFields = new List<FieldWrapper>{
                new FieldWrapper('Name'),
                new FieldWrapper('StageName'),
                new FieldWrapper('Amount'),
                new FieldWrapper('CloseDate'),
                new FieldWrapper('Type')
            };
        } else {
            wrapper.isValid = false;
        }

        return wrapper;
    }

    /* =========================================================
       WRAPPER CLASSES
       ========================================================= */
    public class RecordDisplayWrapper {
        @AuraEnabled public String objectType;
        @AuraEnabled public String objectApiName;
        @AuraEnabled public Id accountId;

        @AuraEnabled public Boolean isValid = true;
        @AuraEnabled public Integer contactCount = 0;
        @AuraEnabled public List<Contact> contacts = new List<Contact>();
        @AuraEnabled public List<FieldWrapper> contactFields = new List<FieldWrapper>();
        @AuraEnabled public List<FieldWrapper> accountFields = new List<FieldWrapper>();
        @AuraEnabled public List<FieldWrapper> opportunityFields = new List<FieldWrapper>();
    }

    public class FieldWrapper {
        @AuraEnabled public String name;
        public FieldWrapper(String name) {
            this.name = name;
        }
    }
}
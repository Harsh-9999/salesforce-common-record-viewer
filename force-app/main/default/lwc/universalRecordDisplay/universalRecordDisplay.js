import { LightningElement, api, wire } from 'lwc';
import getRecordDetails from '@salesforce/apex/UniversalRecordDisplayController.getRecordDetails';

export default class UniversalRecordDisplay extends LightningElement {

    @api recordId;

    recordData;
    error;
    isLoading = true;

    @wire(getRecordDetails, { recordId: '$recordId' })
    wiredRecordDetails({ data, error }) {
        this.isLoading = false;

        if (data) {
            this.recordData = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.recordData = undefined;
        }
    }
    contactColumns = [
    {
        label: 'Contact Name',
        fieldName: 'recordUrl',
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_self'
        }
    },
    {
        label: 'Email',
        fieldName: 'Email',
        type: 'email'
    },
    {
        label: 'Phone',
        fieldName: 'Phone',
        type: 'phone'
    },
    {
        label: 'Title',
        fieldName: 'Title',
        type: 'text'
    },
    {
        label: 'Last Modified',
        fieldName: 'LastModifiedDate',
        type: 'date',
        typeAttributes: {
            year: 'numeric',
            month: '2-digit',
            day: '2-digit'
        }
    }
];


  
    get objectApiName() {
        return this.recordData?.objectApiName;
    }

    get isAccount() {
        return this.recordData?.objectType === 'Account';
    }

    get isContact() {
        return this.recordData?.objectType === 'Contact';
    }

    get isOpportunity() {
        return this.recordData?.objectType === 'Opportunity';
    }

    get isValidOpportunity() {
        return this.isOpportunity && this.recordData?.isValid;
    }

    get isInvalidOpportunity() {
        return this.isOpportunity && !this.recordData?.isValid;
    }

    /* ================= ACCOUNT ================= */
    get contactCount() {
        return this.recordData?.contactCount || 0;
    }

   

    get hasContacts() {
        return this.recordData?.contacts?.length > 0;
    }
    get relatedAccountId() {
    return this.recordData?.accountId;
}
get contactTitle() {
    return `Contact Details (${this.contactCount})`;
}


   get contactRecords() {
    if (!this.recordData?.contacts) {
        return [];
    }


    return this.recordData.contacts.map(con => ({
        ...con,
        recordUrl: `/lightning/r/Contact/${con.Id}/view`
    }));
}


    /* ================= CONTACT ================= */
    get contactDetailFields() {
        return this.recordData?.contactFields || [];
    }

    get accountDetailFields() {
        return this.recordData?.accountFields || [];
    }

    get accountId() {
        return this.recordData?.accountId;
    }

    /* ================= OPPORTUNITY ================= */
    get opportunityFields() {
        return this.recordData?.opportunityFields || [];
    }

    /* ================= ERROR ================= */
    get hasError() {
        return !!this.error;
    }

    get errorMessage() {
        return this.error?.body?.message || 'Unexpected error occurred';
    }
}
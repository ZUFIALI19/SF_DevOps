public with sharing class Techzy {

    private static final Integer DEFAULT_LIMIT = 50;

    public Techzy() {
        // Reserved for initialization logic
    }

    // Search accounts by name (partial match)
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm) {
        String key = '%' + String.escapeSingleQuotes(searchTerm == null ? '' : searchTerm) + '%';
        return [
            SELECT Id, Name, Industry, Phone, Website
            FROM Account
            WHERE Name LIKE :key
            WITH USER_MODE
            ORDER BY Name
            LIMIT :DEFAULT_LIMIT
        ];
    }

    // Get an account together with its contacts
    @AuraEnabled(cacheable=true)
    public static Account getAccountWithContacts(Id accountId) {
        List<Account> results = [
            SELECT Id, Name, Industry,
                   (SELECT Id, FirstName, LastName, Email FROM Contacts)
            FROM Account
            WHERE Id = :accountId
            WITH USER_MODE
            LIMIT 1
        ];
        if (results.isEmpty()) {
            throw new AuraHandledException('Account not found.');
        }
        return results[0];
    }

    // Create an account and its primary contact in one transaction
    @AuraEnabled
    public static Id createAccountWithContact(String accountName, String industry,
                                              String lastName, String email) {
        if (String.isBlank(accountName) || String.isBlank(lastName)) {
            throw new AuraHandledException('Account name and contact last name are required.');
        }

        Savepoint sp = Database.setSavepoint();
        try {
            Account acc = new Account(Name = accountName, Industry = industry);
            insert as user acc;

            Contact con = new Contact(AccountId = acc.Id, LastName = lastName, Email = email);
            insert as user con;

            return acc.Id;
        } catch (Exception e) {
            Database.rollback(sp);
            throw new AuraHandledException('Could not create records: ' + e.getMessage());
        }
    }

    // Update an account's industry and phone
    @AuraEnabled
    public static void updateAccount(Id accountId, String industry, String phone) {
        try {
            Account acc = new Account(Id = accountId, Industry = industry, Phone = phone);
            update as user acc;
        } catch (Exception e) {
            throw new AuraHandledException('Update failed: ' + e.getMessage());
        }
    }

    // Delete an account
    @AuraEnabled
    public static void deleteAccount(Id accountId) {
        try {
            delete as user new Account(Id = accountId);
        } catch (Exception e) {
            throw new AuraHandledException('Delete failed: ' + e.getMessage());
        }
    }
}

//sample apex class created by zufi ali
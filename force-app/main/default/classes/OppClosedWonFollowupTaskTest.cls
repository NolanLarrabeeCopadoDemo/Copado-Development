/**
 * Verifies the Opportunity_Closed_Won_Followup_Task record-triggered flow (US-0000534).
 */
@IsTest
private class OppClosedWonFollowupTaskTest {
    private static final String SUBJECT = 'Schedule customer kickoff call';
    private static Integer extSeq = 0;

    private static String nextExtId() {
        extSeq++;
        return 'T' + String.valueOf(System.currentTimeMillis()) + String.valueOf(extSeq).leftPad(3, '0');
    }

    private static User buildUser(String alias, Id managerId) {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id;
        return new User(
            Alias = alias, LastName = 'Tst' + alias, ProfileId = profileId, ManagerId = managerId,
            Email = alias + '@example.com', Username = alias + System.currentTimeMillis() + '@example.com.tst',
            TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US', IsActive = true
        );
    }

    private static List<Opportunity> buildOpps(Integer count, Id ownerId) {
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < count; i++) {
            opps.add(new Opportunity(
                Name = 'CW Test ' + i, StageName = 'Qualification', CloseDate = Date.today().addDays(30),
                Product_Line__c = 'Software', OwnerId = ownerId, Oppty_Ext_Id__c = nextExtId()
            ));
        }
        return opps;
    }

    private static void setStage(List<Opportunity> opps, String stage) {
        for (Opportunity o : opps) {
            o.StageName = stage;
        }
        update opps;
    }

    private static List<Task> tasksFor(Set<Id> oppIds) {
        return [SELECT Id, OwnerId, WhatId, Subject, ActivityDate, Status, Priority FROM Task WHERE WhatId IN :oppIds AND Subject = :SUBJECT];
    }

    private static void runAsSetup(List<User> users, Boolean doInsert) {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            if (doInsert) {
                insert users;
            } else {
                update users;
            }
        }
    }

    @IsTest
    static void activeOwnerGetsTask() {
        User owner = buildUser('actown', null);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(1, owner.Id);
        insert opps;
        Test.startTest();
        setStage(opps, 'Closed Won');
        Test.stopTest();
        List<Task> tasks = tasksFor(new Map<Id, Opportunity>(opps).keySet());
        Assert.areEqual(1, tasks.size(), 'One task expected');
        Assert.areEqual(owner.Id, tasks[0].OwnerId, 'Task owned by opportunity owner');
        Assert.areEqual(opps[0].Id, tasks[0].WhatId);
        Assert.areEqual(Date.today().addDays(3), tasks[0].ActivityDate);
        Assert.areEqual('Not Started', tasks[0].Status);
        Assert.areEqual('Normal', tasks[0].Priority);
    }

    @IsTest
    static void inactiveOwnerActiveManagerGetsManagerTask() {
        User mgr = buildUser('mgractv', null);
        runAsSetup(new List<User>{ mgr }, true);
        User owner = buildUser('inaown1', mgr.Id);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(1, owner.Id);
        insert opps;
        owner.IsActive = false;
        runAsSetup(new List<User>{ owner }, false);
        Test.startTest();
        setStage(opps, 'Closed Won');
        Test.stopTest();
        List<Task> tasks = tasksFor(new Map<Id, Opportunity>(opps).keySet());
        Assert.areEqual(1, tasks.size(), 'One task expected');
        Assert.areEqual(mgr.Id, tasks[0].OwnerId, 'Task owned by manager');
    }

    @IsTest
    static void inactiveOwnerInactiveManagerGetsNoTask() {
        User mgr = buildUser('mgrina', null);
        runAsSetup(new List<User>{ mgr }, true);
        User owner = buildUser('inaown2', mgr.Id);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(1, owner.Id);
        insert opps;
        owner.IsActive = false;
        mgr.IsActive = false;
        runAsSetup(new List<User>{ owner, mgr }, false);
        Test.startTest();
        setStage(opps, 'Closed Won');
        Test.stopTest();
        Assert.areEqual(0, tasksFor(new Map<Id, Opportunity>(opps).keySet()).size(), 'No task expected');
    }

    @IsTest
    static void inactiveOwnerNoManagerGetsNoTask() {
        User owner = buildUser('inaown3', null);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(1, owner.Id);
        insert opps;
        owner.IsActive = false;
        runAsSetup(new List<User>{ owner }, false);
        Test.startTest();
        setStage(opps, 'Closed Won');
        Test.stopTest();
        Assert.areEqual(0, tasksFor(new Map<Id, Opportunity>(opps).keySet()).size(), 'No task expected');
    }

    @IsTest
    static void reWinCreatesSecondTaskAndEditCreatesNone() {
        User owner = buildUser('rewown', null);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(1, owner.Id);
        insert opps;
        Set<Id> ids = new Map<Id, Opportunity>(opps).keySet();
        Test.startTest();
        setStage(opps, 'Closed Won');
        Assert.areEqual(1, tasksFor(ids).size(), 'First win');
        opps[0].Description = 'Edited while Closed Won';
        update opps;
        Assert.areEqual(1, tasksFor(ids).size(), 'Edit must not create a task');
        setStage(opps, 'Qualification');
        setStage(opps, 'Closed Won');
        Test.stopTest();
        Assert.areEqual(2, tasksFor(ids).size(), 'Re-win creates a second task');
    }

    @IsTest
    static void closedLostGetsNoTask() {
        User owner = buildUser('lostown', null);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(1, owner.Id);
        insert opps;
        Test.startTest();
        setStage(opps, 'Closed Lost');
        Test.stopTest();
        Assert.areEqual(0, tasksFor(new Map<Id, Opportunity>(opps).keySet()).size(), 'No task expected');
    }

    @IsTest
    static void bulkUpdateCreates200Tasks() {
        User owner = buildUser('bulkown', null);
        runAsSetup(new List<User>{ owner }, true);
        List<Opportunity> opps = buildOpps(200, owner.Id);
        insert opps;
        Test.startTest();
        setStage(opps, 'Closed Won');
        Test.stopTest();
        Assert.areEqual(200, tasksFor(new Map<Id, Opportunity>(opps).keySet()).size(), '200 tasks expected');
    }
}
@IsTest
private class SpreadEinControllerTest {
    private class SpreadEinMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            String b = req.getBody() == null ? '' : req.getBody();
            if (b.contains('"operationName":"VehicleLogicalConnections"')) {
                res.setBody(
                    '{"data":{"vehicle":{"logicalConnections":[{"id":"lc1"},{"id":"lc2"}]}}}'
                );
            } else if (b.contains('"operationName":"ResolveVehicleId"')) {
                res.setBody('{"data":{"vehicles":[{"id":"veh1"}]}}');
            } else if (b.contains('"operationName":"VehicleByVin"')) {
                res.setBody(
                    '{"data":{"vehicles":[{' +
                        '"id":"veh1","vin":"WVWZZZ1KZ7W123456","productionNumber":"P1",' +
                        '"fetchedAt":"2024-01-01T00:00:00.000Z","createdAt":"2024-01-02T00:00:00.000Z","updatedAt":"2024-01-03T00:00:00.000Z",' +
                        '"countryOfDelivery":"DE",' +
                        '"productionPlant":{"id":"pl1","name":{"en":"Plant A"}},' +
                        '"model":{"id":"m1","modelSeries":{"en":"C206"}},' +
                        '"variant":{"id":"v1","name":{"en":"Sedan"}},' +
                        '"vehicleModelConfiguration":{"id":"vmc1"},' +
                        '"configuration":{"id":"c1"},' +
                        '"errorReports":[{"id":"e1","errors":[{"DTC":"P0420"}]}]' +
                        '}]}}'
                );
            } else if (b.contains('"operationName":"errorReports"')) {
                res.setBody(
                    '{"data":{"errorReports":[' +
                        '{"id":"e1","errors":[{"DTC":"P0420"}],"fromVehicle":{' +
                        '"vin":"VIN1","variant":{"name":"Variant A","vehicleModel":{"modelSeries":"SeriesX"}}}' +
                        '}]}}'
                );
            } else {
                res.setBody(
                    '{"data":{"whoami":{"name":"n@example.com","email":"n@example.com"}}}'
                );
            }
            return res;
        }
    }

    @TestSetup
    static void setup() {
        Spread_EIN_Settings__c s = new Spread_EIN_Settings__c();
        s.Name = 'Default';
        s.SetupOwnerId = UserInfo.getOrganizationId();
        s.Api_Token__c = 'unit-test-token';
        s.Base_URL__c = 'https://salesforce.app.spread.ai/ein';
        s.Dataset_Id__c = 'urn:ein:dataset:entid:f5401472-bd74-4478-be7b-99034343c5e3';
        insert s;
    }

    @IsTest
    static void getWhoAmI_success() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        Test.startTest();
        SpreadEinController.WhoAmIResponse r = SpreadEinController.getWhoAmI();
        Test.stopTest();
        System.assertEquals('n@example.com', r.name);
        System.assertEquals('n@example.com', r.email);
    }

    @IsTest
    static void getWhoAmI_missingToken() {
        delete [SELECT Id FROM Spread_EIN_Settings__c];
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        Boolean threw = false;
        try {
            SpreadEinController.getWhoAmI();
        } catch (AuraHandledException e) {
            threw = true;
        } catch (Exception e) {
            System.assert(false, 'Unexpected ' + e.getTypeName() + ': ' + e.getMessage());
        }
        System.assert(threw, 'Expected AuraHandledException when API token is missing');
    }

    @IsTest
    static void getErrorReports_success() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        Test.startTest();
        List<SpreadEinController.ErrorReportRow> rows = SpreadEinController.getErrorReports();
        Test.stopTest();
        System.assertEquals(1, rows.size());
        System.assertEquals('e1', rows[0].reportId);
    }

    @IsTest
    static void getErrorReports_missingDataset() {
        Spread_EIN_Settings__c s = Spread_EIN_Settings__c.getOrgDefaults();
        s.Dataset_Id__c = null;
        update s;

        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        Boolean threw = false;
        try {
            SpreadEinController.getErrorReports();
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Expected AuraHandledException when Dataset Id is missing');
    }

    @IsTest
    static void getVehicleByVin_success() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        Test.startTest();
        SpreadEinController.VehicleViewModel vm = SpreadEinController.getVehicleByVin(
            'WVWZZZ1KZ7W123456'
        );
        Test.stopTest();
        System.assertEquals(true, vm.found);
        System.assertEquals('veh1', vm.vehicleId);
        System.assertEquals('WVWZZZ1KZ7W123456', vm.vin);
        System.assertEquals('DE', vm.countryAlpha2);
        System.assertEquals('Plant A', vm.plantName);
        System.assertEquals('C206', vm.modelSeries);
        System.assertEquals('Sedan', vm.variantName);
        System.assertEquals(1, vm.errorReports.size());
        System.assertEquals('P0420', vm.errorReports[0].dtcList);
    }

    @IsTest
    static void getVehicleByVin_notFound() {
        Test.setMock(HttpCalloutMock.class, new VehicleNullMock());
        Test.startTest();
        SpreadEinController.VehicleViewModel vm = SpreadEinController.getVehicleByVin(
            'WVWZZZ1KZ7W123456'
        );
        Test.stopTest();
        System.assertEquals(false, vm.found);
    }

    private class VehicleNullMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"data":{"vehicles":[]}}');
            return res;
        }
    }

    @IsTest
    static void getVehicleByVin_invalidLength() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        Boolean threw = false;
        try {
            SpreadEinController.getVehicleByVin('SHORT');
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Expected invalid VIN');
    }

    @IsTest
    static void getLogicalConnections_emptyWithoutStart() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        SpreadEinController.LogicalConnectionFilterInput f = new SpreadEinController.LogicalConnectionFilterInput();
        f.startCompRefCode = null;
        List<SpreadEinController.LogicalConnectionRow> rows = SpreadEinController.getLogicalConnectionsForVin(
            'WVWZZZ1KZ7W123456',
            f
        );
        System.assertEquals(0, rows.size());
    }

    @IsTest
    static void getLogicalConnections_success() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        SpreadEinController.LogicalConnectionFilterInput f = new SpreadEinController.LogicalConnectionFilterInput();
        f.startCompRefCode = 'COMP-1';
        Test.startTest();
        List<SpreadEinController.LogicalConnectionRow> rows = SpreadEinController.getLogicalConnectionsForVin(
            'WVWZZZ1KZ7W123456',
            f
        );
        Test.stopTest();
        System.assertEquals(2, rows.size());
        System.assertEquals('lc1', rows[0].connectionId);
        System.assertEquals('lc2', rows[1].connectionId);
    }

    @IsTest
    static void getLogicalConnections_withEndFilter() {
        Test.setMock(HttpCalloutMock.class, new SpreadEinMock());
        SpreadEinController.LogicalConnectionFilterInput f = new SpreadEinController.LogicalConnectionFilterInput();
        f.startCompRefCode = 'COMP-1';
        f.endCompRefCode = 'COMP-2';
        Test.startTest();
        List<SpreadEinController.LogicalConnectionRow> rows = SpreadEinController.getLogicalConnectionsForVin(
            'WVWZZZ1KZ7W123456',
            f
        );
        Test.stopTest();
        System.assertEquals(2, rows.size());
    }
}

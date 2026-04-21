/**
 * SPREAD EIN GraphQL (/ein) callouts.
 *
 * Vehicle-by-VIN: `vehicles` rejects `vin`, `filter`, `vins`; tenant uses `where: { vin: $vin }`.
 * `model.modelSeries` and `variant.name` are String; `productionPlant.name` is LocalizedString (`{ en }`).
 * `countryOfDelivery` is scalar CountryCode — no sub-selection.
 */
public with sharing class SpreadEinController {
    private static final String DEFAULT_EIN_URL = 'https://salesforce.app.spread.ai/ein';

    private static final String QUERY_RESOLVE_VEHICLE_ID =
        'query ResolveVehicleId($datasetId: ID!, $vin: ID!) { ' +
        'vehicles(datasetId: $datasetId, where: { vin: $vin }) { id } }';

    private static final String QUERY_VEHICLE_BY_VIN =
        'query VehicleByVin($datasetId: ID!, $vin: ID!) { ' +
        'vehicles(datasetId: $datasetId, where: { vin: $vin }) { ' +
        'id vin productionNumber fetchedAt createdAt updatedAt ' +
        'countryOfDelivery ' +
        'productionPlant { id name { en } } ' +
        'model { id modelSeries } ' +
        'variant { id name } ' +
        'vehicleModelConfiguration { id } ' +
        'configuration { id } ' +
        'errorReports { id errors { DTC } } ' +
        '} }';

    public class WhoAmIResponse {
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String email;
    }

    public class ErrorReportRow {
        @AuraEnabled
        public String reportId;
        @AuraEnabled
        public String dtcList;
        @AuraEnabled
        public String vin;
        @AuraEnabled
        public String variantName;
        @AuraEnabled
        public String modelSeries;
    }

    public class VehicleViewModel {
        @AuraEnabled
        public Boolean found;
        @AuraEnabled
        public String vehicleId;
        @AuraEnabled
        public String vin;
        @AuraEnabled
        public String productionNumber;
        @AuraEnabled
        public String fetchedAt;
        @AuraEnabled
        public String createdAt;
        @AuraEnabled
        public String updatedAt;
        @AuraEnabled
        public String countryOfDeliveryId;
        @AuraEnabled
        public String countryAlpha2;
        @AuraEnabled
        public String plantId;
        @AuraEnabled
        public String plantName;
        @AuraEnabled
        public String modelId;
        @AuraEnabled
        public String modelSeries;
        @AuraEnabled
        public String variantId;
        @AuraEnabled
        public String variantName;
        @AuraEnabled
        public String vehicleModelConfigurationId;
        @AuraEnabled
        public String configurationId;
        @AuraEnabled
        public List<ErrorReportRow> errorReports;
    }

    public class LogicalConnectionFilterInput {
        /** Required by SPREAD when traversing signal paths from a component ref. */
        @AuraEnabled
        public String startCompRefCode;
        /** Optional paired end filter (see EIN SDL). */
        @AuraEnabled
        public String endCompRefCode;
    }

    public class LogicalConnectionRow {
        @AuraEnabled
        public String connectionId;
    }

    @AuraEnabled(cacheable=false)
    public static WhoAmIResponse getWhoAmI() {
        Spread_EIN_Settings__c cfg = readConfig();
        String body = buildGraphQlJsonBody(
            'query whoami { whoami { name email } }',
            null,
            'whoami'
        );
        HttpResponse res = postGraphQl(cfg, body);
        Map<String, Object> root = parseGraphQlEnvelope(res);

        Map<String, Object> data = (Map<String, Object>) root.get('data');
        Map<String, Object> who = (Map<String, Object>) data.get('whoami');
        if (who == null) {
            throw new AuraHandledException(
                'SPREAD response missing whoami: ' + abbreviate(res.getBody(), 500)
            );
        }

        WhoAmIResponse out = new WhoAmIResponse();
        out.name = (String) who.get('name');
        out.email = (String) who.get('email');
        return out;
    }

    @AuraEnabled(cacheable=false)
    public static List<ErrorReportRow> getErrorReports() {
        Spread_EIN_Settings__c cfg = readConfig();
        if (String.isBlank(cfg.Dataset_Id__c)) {
            throw new AuraHandledException(
                'Set Spread EIN Settings (org default): Dataset Id for errorReports.'
            );
        }

        String datasetId = escapeGraphQlString(cfg.Dataset_Id__c.trim());
        String graphQuery =
            'query errorReports { errorReports(datasetId: "' +
            datasetId +
            '") { id errors { DTC } fromVehicle { vin variant { name vehicleModel { modelSeries } } } } }';
        String body = buildGraphQlJsonBody(graphQuery, null, 'errorReports');
        HttpResponse res = postGraphQl(cfg, body);
        Map<String, Object> root = parseGraphQlEnvelope(res);

        Map<String, Object> data = (Map<String, Object>) root.get('data');
        Object rawList = data.get('errorReports');
        if (rawList == null) {
            return new List<ErrorReportRow>();
        }
        if (!(rawList instanceof List<Object>)) {
            throw new AuraHandledException(
                'SPREAD response missing errorReports list: ' + abbreviate(res.getBody(), 500)
            );
        }

        List<ErrorReportRow> rows = new List<ErrorReportRow>();
        for (Object item : (List<Object>) rawList) {
            if (!(item instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> rowMap = (Map<String, Object>) item;
            ErrorReportRow row = new ErrorReportRow();
            row.reportId = (String) rowMap.get('id');

            List<String> dtcs = new List<String>();
            Object errsObj = rowMap.get('errors');
            if (errsObj instanceof List<Object>) {
                for (Object eo : (List<Object>) errsObj) {
                    if (eo instanceof Map<String, Object>) {
                        Object dtc = ((Map<String, Object>) eo).get('DTC');
                        if (dtc != null) {
                            dtcs.add(String.valueOf(dtc));
                        }
                    }
                }
            }
            row.dtcList = String.join(dtcs, ', ');

            Map<String, Object> fv = (Map<String, Object>) rowMap.get('fromVehicle');
            if (fv != null) {
                row.vin = (String) fv.get('vin');
                Map<String, Object> variant = (Map<String, Object>) fv.get('variant');
                if (variant != null) {
                    row.variantName = spreadLabelToString(variant.get('name'));
                    Map<String, Object> vm = (Map<String, Object>) variant.get('vehicleModel');
                    if (vm != null) {
                        row.modelSeries = spreadLabelToString(vm.get('modelSeries'));
                    }
                }
            }
            rows.add(row);
        }
        return rows;
    }

    @AuraEnabled(cacheable=false)
    public static VehicleViewModel getVehicleByVin(String vin) {
        Spread_EIN_Settings__c cfg = readConfig();
        if (String.isBlank(cfg.Dataset_Id__c)) {
            throw new AuraHandledException(
                'Set Spread EIN Settings (org default): Dataset Id.'
            );
        }
        String normalizedVin = normalizeVin(vin);

        Map<String, Object> variables = new Map<String, Object>{
            'datasetId' => cfg.Dataset_Id__c.trim(),
            'vin' => normalizedVin
        };
        String body = buildGraphQlJsonBody(
            QUERY_VEHICLE_BY_VIN,
            variables,
            'VehicleByVin'
        );
        HttpResponse res = postGraphQl(cfg, body);
        Map<String, Object> root = parseGraphQlEnvelope(res);

        Map<String, Object> data = (Map<String, Object>) root.get('data');
        Map<String, Object> v = firstVehicleEntryFromData(data, 'vehicles');
        VehicleViewModel vm = new VehicleViewModel();
        vm.found = false;
        vm.errorReports = new List<ErrorReportRow>();

        if (v == null) {
            return vm;
        }
        vm.found = true;
        vm.vehicleId = (String) v.get('id');
        vm.vin = (String) v.get('vin');
        vm.productionNumber = (String) v.get('productionNumber');
        vm.fetchedAt = formatDateTime(v.get('fetchedAt'));
        vm.createdAt = formatDateTime(v.get('createdAt'));
        vm.updatedAt = formatDateTime(v.get('updatedAt'));

        applyCountryOfDelivery(vm, v.get('countryOfDelivery'));

        Map<String, Object> plant = (Map<String, Object>) v.get('productionPlant');
        if (plant != null) {
            vm.plantId = (String) plant.get('id');
            vm.plantName = spreadLabelToString(plant.get('name'));
        }

        Map<String, Object> model = (Map<String, Object>) v.get('model');
        if (model != null) {
            vm.modelId = (String) model.get('id');
            vm.modelSeries = spreadLabelToString(model.get('modelSeries'));
        }

        Map<String, Object> variant = (Map<String, Object>) v.get('variant');
        if (variant != null) {
            vm.variantId = (String) variant.get('id');
            vm.variantName = spreadLabelToString(variant.get('name'));
        }

        Map<String, Object> vmc = (Map<String, Object>) v.get('vehicleModelConfiguration');
        if (vmc != null) {
            vm.vehicleModelConfigurationId = (String) vmc.get('id');
        }

        Map<String, Object> conf = (Map<String, Object>) v.get('configuration');
        if (conf != null) {
            vm.configurationId = (String) conf.get('id');
        }

        Object erList = v.get('errorReports');
        if (erList instanceof List<Object>) {
            for (Object er : (List<Object>) erList) {
                if (!(er instanceof Map<String, Object>)) {
                    continue;
                }
                Map<String, Object> rowMap = (Map<String, Object>) er;
                ErrorReportRow row = new ErrorReportRow();
                row.reportId = (String) rowMap.get('id');
                row.vin = vm.vin;
                List<String> dtcs = new List<String>();
                Object errsObj = rowMap.get('errors');
                if (errsObj instanceof List<Object>) {
                    for (Object eo : (List<Object>) errsObj) {
                        if (eo instanceof Map<String, Object>) {
                            Object dtc = ((Map<String, Object>) eo).get('DTC');
                            if (dtc != null) {
                                dtcs.add(String.valueOf(dtc));
                            }
                        }
                    }
                }
                row.dtcList = String.join(dtcs, ', ');
                row.variantName = vm.variantName;
                row.modelSeries = vm.modelSeries;
                vm.errorReports.add(row);
            }
        }

        return vm;
    }

    /**
     * CAN-style signal paths: requires startCompRefCode per SPREAD pairing rules.
     * If filter or startCompRefCode is blank, returns an empty list (no callout).
     */
    @AuraEnabled(cacheable=false)
    public static List<LogicalConnectionRow> getLogicalConnectionsForVin(
        String vin,
        LogicalConnectionFilterInput filter
    ) {
        if (filter == null || String.isBlank(filter.startCompRefCode)) {
            return new List<LogicalConnectionRow>();
        }

        Spread_EIN_Settings__c cfg = readConfig();
        if (String.isBlank(cfg.Dataset_Id__c)) {
            throw new AuraHandledException(
                'Set Spread EIN Settings (org default): Dataset Id.'
            );
        }
        String normalizedVin = normalizeVin(vin);

        String vehicleGraphId = resolveVehicleGraphId(cfg, normalizedVin);
        if (String.isBlank(vehicleGraphId)) {
            return new List<LogicalConnectionRow>();
        }

        Map<String, Object> variables = new Map<String, Object>{
            'datasetId' => cfg.Dataset_Id__c.trim(),
            'vehicleId' => vehicleGraphId,
            'start' => filter.startCompRefCode.trim()
        };
        String lcArgs = 'startCompRefCode: $start';
        if (!String.isBlank(filter.endCompRefCode)) {
            lcArgs += ', endCompRefCode: $end';
            variables.put('end', filter.endCompRefCode.trim());
        }
        String graphQuery =
            'query VehicleLogicalConnections($datasetId: ID!, $vehicleId: ID!, $start: String!' +
            (variables.containsKey('end') ? ', $end: String!' : '') +
            ') { vehicle(datasetId: $datasetId, id: $vehicleId) { logicalConnections(' +
            lcArgs +
            ') { id } } }';

        String body = buildGraphQlJsonBody(
            graphQuery,
            variables,
            'VehicleLogicalConnections'
        );
        HttpResponse res = postGraphQl(cfg, body);
        Map<String, Object> root = parseGraphQlEnvelope(res);

        Map<String, Object> data = (Map<String, Object>) root.get('data');
        Map<String, Object> veh = (Map<String, Object>) data.get('vehicle');
        if (veh == null) {
            return new List<LogicalConnectionRow>();
        }

        Object lcList = veh.get('logicalConnections');
        List<LogicalConnectionRow> out = new List<LogicalConnectionRow>();
        if (!(lcList instanceof List<Object>)) {
            return out;
        }
        for (Object o : (List<Object>) lcList) {
            if (!(o instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> m = (Map<String, Object>) o;
            LogicalConnectionRow row = new LogicalConnectionRow();
            row.connectionId = (String) m.get('id');
            out.add(row);
        }
        return out;
    }

    /**
     * SPREAD returns `vehicles` as a list or Relay-style { edges { node } }.
     */
    private static Map<String, Object> firstVehicleEntryFromData(
        Map<String, Object> data,
        String fieldName
    ) {
        if (data == null || String.isBlank(fieldName)) {
            return null;
        }
        Object raw = data.get(fieldName);
        if (raw instanceof List<Object>) {
            List<Object> lst = (List<Object>) raw;
            if (lst.isEmpty()) {
                return null;
            }
            Object first = lst[0];
            return first instanceof Map<String, Object>
                ? (Map<String, Object>) first
                : null;
        }
        if (raw instanceof Map<String, Object>) {
            Map<String, Object> conn = (Map<String, Object>) raw;
            Object edgesObj = conn.get('edges');
            if (edgesObj instanceof List<Object>) {
                List<Object> edges = (List<Object>) edgesObj;
                if (edges.isEmpty()) {
                    return null;
                }
                Object e0 = edges[0];
                if (e0 instanceof Map<String, Object>) {
                    Object node = ((Map<String, Object>) e0).get('node');
                    if (node instanceof Map<String, Object>) {
                        return (Map<String, Object>) node;
                    }
                }
            }
        }
        return null;
    }

    /**
     * CountryCode scalar, or legacy object shape { id, alpha2 } from older SDL.
     */
    private static void applyCountryOfDelivery(
        VehicleViewModel vm,
        Object countryOfDeliveryNode
    ) {
        if (countryOfDeliveryNode == null) {
            return;
        }
        if (countryOfDeliveryNode instanceof Map<String, Object>) {
            Map<String, Object> cc = (Map<String, Object>) countryOfDeliveryNode;
            vm.countryOfDeliveryId = (String) cc.get('id');
            vm.countryAlpha2 = (String) cc.get('alpha2');
            return;
        }
        vm.countryAlpha2 = String.valueOf(countryOfDeliveryNode);
    }

    private static String resolveVehicleGraphId(
        Spread_EIN_Settings__c cfg,
        String normalizedVin
    ) {
        Map<String, Object> variables = new Map<String, Object>{
            'datasetId' => cfg.Dataset_Id__c.trim(),
            'vin' => normalizedVin
        };
        String body = buildGraphQlJsonBody(
            QUERY_RESOLVE_VEHICLE_ID,
            variables,
            'ResolveVehicleId'
        );
        HttpResponse res = postGraphQl(cfg, body);
        Map<String, Object> root = parseGraphQlEnvelope(res);
        Map<String, Object> data = (Map<String, Object>) root.get('data');
        Map<String, Object> row = firstVehicleEntryFromData(data, 'vehicles');
        return row == null ? null : (String) row.get('id');
    }

    private static String normalizeVin(String vin) {
        if (vin == null) {
            throw new AuraHandledException('VIN is required.');
        }
        String v = vin.trim().toUpperCase();
        if (v.length() != 17) {
            throw new AuraHandledException(
                'VIN must be 17 characters (ISO 3779). Got length ' + v.length() + '.'
            );
        }
        return v;
    }

    private static String formatDateTime(Object node) {
        if (node == null) {
            return null;
        }
        return String.valueOf(node);
    }

    private static String buildGraphQlJsonBody(
        String query,
        Map<String, Object> variables,
        String operationName
    ) {
        Map<String, Object> body = new Map<String, Object>{ 'query' => query };
        if (variables != null && !variables.isEmpty()) {
            body.put('variables', variables);
        }
        if (String.isNotBlank(operationName)) {
            body.put('operationName', operationName);
        }
        return JSON.serialize(body);
    }

    private static Spread_EIN_Settings__c readConfig() {
        Spread_EIN_Settings__c cfg = Spread_EIN_Settings__c.getOrgDefaults();
        if (String.isBlank(cfg.Api_Token__c)) {
            throw new AuraHandledException(
                'Set Spread EIN Settings (org default): API Token (X-Api-Token).'
            );
        }
        return cfg;
    }

    private static HttpResponse postGraphQl(Spread_EIN_Settings__c cfg, String jsonBody) {
        String endpoint = String.isNotBlank(cfg.Base_URL__c)
            ? cfg.Base_URL__c.trim()
            : DEFAULT_EIN_URL;

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Accept', 'application/json');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('X-Api-Token', cfg.Api_Token__c);
        req.setBody(jsonBody);
        req.setTimeout(120000);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new AuraHandledException(
                'SPREAD HTTP ' +
                    res.getStatusCode() +
                    ': ' +
                    abbreviate(res.getBody(), 500)
            );
        }
        return res;
    }

    private static Map<String, Object> parseGraphQlEnvelope(HttpResponse res) {
        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(
            res.getBody()
        );
        if (root.containsKey('errors')) {
            throw new AuraHandledException(
                'SPREAD GraphQL errors: ' +
                    abbreviate(JSON.serialize(root.get('errors')), 500)
            );
        }
        Map<String, Object> data = (Map<String, Object>) root.get('data');
        if (data == null) {
            throw new AuraHandledException(
                'SPREAD response missing data: ' + abbreviate(res.getBody(), 500)
            );
        }
        return root;
    }

    private static String escapeGraphQlString(String value) {
        return value.replace('\\', '\\\\').replace('"', '\\"');
    }

    /**
     * SPREAD often returns localized maps ({ "en": "..." }); also allows plain strings.
     */
    private static String spreadLabelToString(Object node) {
        if (node == null) {
            return null;
        }
        if (node instanceof String) {
            return (String) node;
        }
        if (node instanceof Map<String, Object>) {
            Map<String, Object> m = (Map<String, Object>) node;
            if (m.containsKey('en') && m.get('en') != null) {
                return String.valueOf(m.get('en'));
            }
            for (Object v : m.values()) {
                if (v != null) {
                    return String.valueOf(v);
                }
            }
        }
        return String.valueOf(node);
    }

    private static String abbreviate(String s, Integer maxLen) {
        if (s == null) {
            return '';
        }
        return s.length() > maxLen ? s.substring(0, maxLen) + '\u2026' : s;
    }
}

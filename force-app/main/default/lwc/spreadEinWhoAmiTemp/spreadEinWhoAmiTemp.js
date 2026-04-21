import { LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getWhoAmI from '@salesforce/apex/SpreadEinController.getWhoAmI';
import getErrorReports from '@salesforce/apex/SpreadEinController.getErrorReports';
import getVehicleByVin from '@salesforce/apex/SpreadEinController.getVehicleByVin';
import getLogicalConnectionsForVin from '@salesforce/apex/SpreadEinController.getLogicalConnectionsForVin';

const ERROR_COLUMNS = [
    { label: 'Report Id', fieldName: 'reportId', type: 'text', wrapText: true },
    { label: 'DTC', fieldName: 'dtcList', type: 'text' },
    { label: 'VIN', fieldName: 'vin', type: 'text' },
    { label: 'Variant', fieldName: 'variantName', type: 'text', wrapText: true },
    { label: 'Model series', fieldName: 'modelSeries', type: 'text' }
];

const LOGICAL_COLUMNS = [
    { label: 'Connection Id', fieldName: 'connectionId', type: 'text', wrapText: true }
];

const VEHICLE_ERROR_COLUMNS = [
    { label: 'Report Id', fieldName: 'reportId', type: 'text', wrapText: true },
    { label: 'DTC', fieldName: 'dtcList', type: 'text' }
];

function extractApexErrorMessage(error) {
    if (!error) {
        return '';
    }
    if (error.body) {
        const b = error.body;
        if (typeof b.message === 'string' && b.message) {
            return b.message;
        }
        if (Array.isArray(b.pageErrors) && b.pageErrors.length) {
            return b.pageErrors.map((p) => p.message).join('; ');
        }
        if (b.output && Array.isArray(b.output.errors) && b.output.errors.length) {
            return b.output.errors.map((o) => o.message).join('; ');
        }
    }
    return typeof error.message === 'string' ? error.message : '';
}

export default class SpreadEinWhoAmiTemp extends LightningElement {
    who;
    errorRows;
    vehicle;
    logicalRows;
    vinValue = '';
    startCompRefCode = '';
    endCompRefCode = '';
    error;
    loading;
    errorColumns = ERROR_COLUMNS;
    logicalColumns = LOGICAL_COLUMNS;
    vehicleErrorColumns = VEHICLE_ERROR_COLUMNS;
    activeSectionNames = 'whoami,vehicle';

    connectedCallback() {
        this.refreshWhoAmi();
    }

    handleVinChange(event) {
        this.vinValue = (event.target.value || '').toUpperCase();
    }

    handleStartRefChange(event) {
        this.startCompRefCode = event.target.value;
    }

    handleEndRefChange(event) {
        this.endCompRefCode = event.target.value;
    }

    handleRefreshWhoAmi() {
        this.refreshWhoAmi();
    }

    handleLoadErrorReports() {
        this.refreshErrorReports();
    }

    handleLoadVehicle() {
        this.refreshVehicle();
    }

    handleLoadLogicalConnections() {
        this.refreshLogicalConnections();
    }

    get hasVehicleErrorRows() {
        return (
            this.vehicle &&
            this.vehicle.found &&
            this.vehicle.errorReports &&
            this.vehicle.errorReports.length > 0
        );
    }

    async refreshWhoAmi() {
        this.loading = true;
        this.error = undefined;
        this.who = undefined;
        try {
            this.who = await getWhoAmI();
        } catch (e) {
            this.toastError('SPREAD whoami failed', e);
        } finally {
            this.loading = false;
        }
    }

    async refreshErrorReports() {
        this.loading = true;
        this.error = undefined;
        this.errorRows = undefined;
        try {
            this.errorRows = await getErrorReports();
        } catch (e) {
            this.toastError('SPREAD errorReports failed', e);
        } finally {
            this.loading = false;
        }
    }

    async refreshVehicle() {
        const vin = (this.vinValue || '').trim();
        if (vin.length !== 17) {
            this.toastError('Invalid VIN', {
                message: 'Enter a 17-character VIN before loading vehicle data.'
            });
            return;
        }
        this.loading = true;
        this.error = undefined;
        this.vehicle = undefined;
        this.logicalRows = undefined;
        try {
            this.vehicle = await getVehicleByVin({ vin });
        } catch (e) {
            this.toastError('SPREAD vehicle lookup failed', e);
        } finally {
            this.loading = false;
        }
    }

    async refreshLogicalConnections() {
        const vin = (this.vinValue || '').trim();
        if (vin.length !== 17) {
            this.toastError('Invalid VIN', {
                message: 'Enter a 17-character VIN before loading logical connections.'
            });
            return;
        }
        if (!this.startCompRefCode || !this.startCompRefCode.trim()) {
            this.toastError('Missing start ref', {
                message: 'Enter startCompRefCode (component ref) per SPREAD pairing rules.'
            });
            return;
        }
        this.loading = true;
        this.error = undefined;
        this.logicalRows = undefined;
        const filter = {
            startCompRefCode: this.startCompRefCode.trim(),
            endCompRefCode: this.endCompRefCode ? this.endCompRefCode.trim() : null
        };
        try {
            this.logicalRows = await getLogicalConnectionsForVin({
                vin,
                filter
            });
        } catch (e) {
            this.toastError('SPREAD logicalConnections failed', e);
        } finally {
            this.loading = false;
        }
    }

    toastError(title, e) {
        const msg =
            (e && typeof e.message === 'string' && e.message) ||
            extractApexErrorMessage(e) ||
            'Unknown error calling SPREAD';
        this.error = msg;
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message: msg,
                variant: 'error',
                mode: 'sticky'
            })
        );
    }
}

% from https://www.fieldtriptoolbox.org/example/other/bids_eeg/
ftPath   = '../../../m-lib/fieldtrip/'; 
addpath(ftPath); ft_defaults;
bidsPath = '../../bids/';
rawPath  = '../../bids/sourcedata/';

%% per-subject information
sub         = 'SGV';
age         = 53;
sex         = 'm';
%capsize     = 56;
filepattern = '11.12.2025_11-38.csv';

%% files
eegfilename   = [rawPath, filepattern];
bvisionname   = [rawPath, sub, '_brainbit.vhdr'];

eeg         = readmatrix(eegfilename, 'NumHeaderLines', 1, ...
              'Delimiter', ';', 'DecimalSeparator', ',', 'Range','A:D')';
chans       = readtable(eegfilename, 'Delimiter', ';', 'Range','A:D');

%% electrodes
allElecs     = ft_read_sens('standard_1020.elc'); % in fieldtrip templates
idx       = find(ismember(allElecs.label, chans.Properties.VariableNames));
[elecs.chanpos, elecs.chantype, elecs.chanunit, elecs.elecpos, elecs.label, elecs.type, elecs.unit] = ...
    deal(allElecs.chanpos(idx,:), allElecs.chantype(idx), allElecs.chanunit(idx), ...
    allElecs.elecpos(idx,:), allElecs.label(idx), 'eeg1020', 'mm');

%% start time
tstring = extractBetween(eegfilename, 'data/', '.csv');
tstamp  = datetime(tstring, 'InputFormat', 'dd.MM.yyyy_hh-mm', ...
                            'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''); 

%% header
hdr = [];
hdr.Fs          = 250; % sampling frequency
hdr.nChans      = 4; % number of channels
hdr.nSamples    = size(eeg, 1); % number of samples per trial
hdr.nSamplesPre = 0; % number of pre-trigger samples in each trial
hdr.nTrials     = 1; % number of trials
hdr.label       = elecs.label; % Nx1 cell-array with the label of each channel
hdr.chantype    = elecs.chantype; % Nx1 cell-array with the channel type, see FT_CHANTYPE
hdr.chanunit    = elecs.chanunit; % Nx1 cell-array with the physical units, see FT_CHANUNIT

%% events and onsets
binSize  = 30; % 30 seconds
binStart = 10; % start 10s after beginning of recording
nbins    = floor((size(eeg, 2) - binStart*hdr.Fs) / hdr.Fs / binSize); % how many bins fit into recording
tsample  = (binStart * hdr.Fs):(binSize * hdr.Fs):(binStart * hdr.Fs +  nbins * binSize * hdr.Fs);
ttimes   = tstamp + seconds((tsample) / hdr.Fs); 

sample      = [1; [tsample+1]'];
onset       = ((sample-1) * (1/hdr.Fs));
duration    = (zeros(numel(onset),1) + (1/hdr.Fs));
markerValue = [{''}; repmat({'BinMarker'}, numel(ttimes), 1)];
markerType  = [{'New Segment'}; repmat({'Stimulus'}, numel(ttimes) ,1)];
timestamp   = [cellstr(tstamp); cellstr(ttimes')];
cfgtable    = table(sample, onset, duration, markerType, markerValue, timestamp);
event       = struct('type', markerType, 'sample', num2cell(sample), 'value', markerValue, ...
               'offset', [], 'duration', 1/hdr.Fs, 'timestamp', timestamp);

%% convert to brainvision format
ft_write_data(bvisionname, eeg, 'dataformat', 'brainvision_eeg', 'header', hdr, 'event', event);

%% standard cfg for data2bids
cfg = [];
cfg.method    = 'copy';
cfg.suffix    = 'eeg';
cfg.dataset   = bvisionname;
cfg.bidsroot  = bidsPath;
cfg.sub       = sub;
cfg.scans.acq_time = event(1).timestamp; % convert to RFC 3339, UTC+0

cfg.participants.age = age;
cfg.participants.sex = sex;

cfg.InstitutionName             = 'University of Regensburg';
cfg.InstitutionalDepartmentName = 'Institute for Psychology';
cfg.InstitutionAddress          = 'Universitaetsstrasse 31, 93053 Regensburg, Germany';
cfg.Manufacturer                = 'Brainbit, New York, USA';
cfg.ManufacturersModelName      = 'Brainbit Headband';
cfg.dataset_description.Name    = 'Wakeup-time';
cfg.dataset_description.Authors = {'Gregor Volberg', 'Brigitte Kudielka', 'Stefan Wüst'};

cfg.TaskName        = 'wakeup';
cfg.TaskDescription = 'EEG was recorded during sleep (task-free) for assessing the wakeup time.';

cfg.eeg.PowerLineFrequency = 50;   
cfg.eeg.EEGReference       = 'Fpz';
cfg.eeg.EEGGround          = []; % around Fpz, see https://sdk.brainbit.com/device-brainbit/
cfg.eeg.CapManufacturer    = 'Brainbit'; 
cfg.eeg.CapManufacturersModelName = 'Brainbit Headband'; 
cfg.eeg.EEGChannelCount    = 4;
cfg.eeg.EOGChannelCount    = 0; 
cfg.eeg.RecordingType      = 'continuous';
cfg.eeg.EEGPlacementScheme = '10-20';
cfg.eeg.SoftwareFilters    = 'n/a';
cfg.eeg.HeadCircumference  = 'n/a'; 

cfg.electrodes                      = elecs;
cfg.electrodes.type                 = 'dry';
cfg.coordsystem.EEGCoordinateSystem = 'CapTrak'; % RAS orientation
cfg.coordsystem.EEGCoordinateUnits  = 'mm';

cfg.events = cfgtable;

data2bids(cfg);


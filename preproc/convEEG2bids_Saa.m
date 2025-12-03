% from https://www.fieldtriptoolbox.org/example/other/bids_eeg/
ftPath   = '../../../m-lib/fieldtrip/'; 
addpath(ftPath); ft_defaults;
bidsPath = '../../bids/';
rawPath  = '../../bids/sourcedata/';

%% per-subject information (modify these)
sub = 'Saa';
age = 20;
sex = 'f';
%capsize = 56;

%% files
eegfilename = [rawPath, 'brainbit 28.11.2025_09-01.csv'];
eeg         = readmatrix(eegfilename, 'NumHeaderLines', 1, ...
              'Delimiter', ';', 'DecimalSeparator', ',', 'Range','A:D');

fid  = fopen(eegfilename, 'r');
tmp  = textscan(fid, '%s', 1);
fclose(fid);
eeg_elecs      = strsplit(char(eeg_elecs{:}), ';');
eeg_elecs(5:6) = [];
clear tmp

allElecs     = ft_read_sens('standard_1020.elc'); % in fieldtrip templates
removeElecs  = find(~ismember(allElecs.label, eeg_elecs));
elecs  = allElecs;
elecs.chanpos(removeElecs,:) = [];
elecs.chantype(removeElecs)  = [];
elecs.chanunit(removeElecs)  = [];
elecs.elecpos(removeElecs,:) = [];
elecs.label(removeElecs)     = [];

%% start time
tstring = extractBetween(eegfilename, 'brainbit ', '.csv');
t2 = datetime(tstring, 'InputFormat', 'dd.MM.yyyy_hh-mm');
t3 = datetime(t2, 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z''');
Fs = 250; 
binSize = 30; %30 seconds
bins = floor(size(eeg,1) / Fs / binSize);
t3 + seconds(0:binSize:binSize*bins);


a = strsplit(eegfilename, ' ');
b = strsplit(a{2}, '.csv');
c = strsplit(eegfilename, '(?s)\d(.*)\d', 'DelimiterType','RegularExpression');
extract(eegfilename, '(?s)\d(.*)\d')
datetime(protocol.date, 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z''');
%% events and onsets
event = ft_read_event(eegfilename);
event = ft_filter_event(event, 'type', 'Stimulus'); % 234 trials
event = event(ismember({event.value}, {'S 20'})); % keep only 

vpixxOffset_s       = 0.006; % fix offset of 6 ms at ViewPixx
vpixxOffset_samples = vpixxOffset_s / (1/hdr.Fs);

sample   = ([event(:).sample]-vpixxOffset_samples)'; 
onset    = ((sample - 1) * (1/hdr.Fs));
duration = zeros(numel(onset),1) + (1/hdr.Fs);
markerValue    = {event.value}';
markerType     = {event.type}';
cfgtable = table(sample, onset, duration, markerType, markerValue);
protable = array2table(protocol.protocol, ...
             'VariableNames', {'blocknum', 'trialnum', 'keyCode', 'rating', 'responseTime', ...
             'movement', 'movType', 'plannedISI', 'actualISI', 'CueTime', 'TaskTime'});
protable.movement = cellstr(categorical(protable.movement, 1:3, {'mouth', 'shoulder', 'forward'}));
protable.movType  = cellstr(categorical(protable.movType, 21:22, {'real', 'imagined'}));
alltable = [cfgtable, protable]; % added information from stimulus protocol file
%alltable.type = char(alltable.type);

%% standard cfg for data2bids
cfg = [];
cfg.method    = 'copy';
cfg.suffix    = 'eeg';
cfg.dataset   = eegfilename;
cfg.bidsroot  = bidsPath;
cfg.sub       = sub;
cfg.scans.acq_time = datetime(protocol.date, 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''); % convert to RFC 3339, UTC+0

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
cfg.eeg.EEGReference       = 'FCz';
cfg.eeg.EEGGround          = 'AFz'; 
cfg.eeg.CapManufacturer    = 'Brainbit'; 
cfg.eeg.CapManufacturersModelName = 'Brainbit Headband'; 
cfg.eeg.EEGChannelCount    = 4;
cfg.eeg.EOGChannelCount    = 0; 
cfg.eeg.RecordingType      = 'continuous';
cfg.eeg.EEGPlacementScheme = '10-10';
cfg.eeg.SoftwareFilters    = 'n/a';
cfg.eeg.HeadCircumference  = 'n/a'; 

cfg.elec                   = elecs;
cfg.coordsystem.EEGCoordinateSystem = 'CapTrak'; % RAS orientation
cfg.coordsystem.EEGCoordinateUnits  = 'mm';

%% these do not work
%cfg.channels.low_cutoff    = 0.1;
%cfg.channels.high_cutoff    = 1000;
%cfg.electrodes.type        = 'ring';
%cfg.electrodes.material    = 'Ag/AgCl'; 

%%
%alltable.truth    = cellstr(alltable.truth);
%alltable.language = cellstr(alltable.language);
%alltable.visual   = cellstr(alltable.visual);
cfg.events = alltable;%cfgevt.event;

data2bids(cfg);


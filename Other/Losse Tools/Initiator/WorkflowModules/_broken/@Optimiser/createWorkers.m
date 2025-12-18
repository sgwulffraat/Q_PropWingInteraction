%%% Creates workers (Initiator controllers); by default a single worker is created
% parallelWorkers: number of parallel workers
function createWorkers(obj,parallelWorkers)
% parallelWorkers: 0=only a single worker, 
tid = tic;

inputFile  = obj.Controller.XMLFile;
inputFileFormat = strrep(inputFile, '.xml', '_%u.xml');

poolsize = matlabpool('size');

% recreate pool if the pool size is incorrect
if parallelWorkers > 0
    obj.showMessage('Adjusting Matlab pool size');
    if poolsize > 0
        matlabpool close
    end
    
    warning('off','all');
    matlabpool(parallelWorkers)
    warning('on','all');
end

% create copies of the input files
numWorkers = parallelWorkers + 1;

for i=1:numWorkers
    inputCopy = sprintf(inputFileFormat,i);
    copyfile(inputFile,inputCopy);
    obj.Data.WorkerFiles{i} = sprintf(obj.WorkerFileFormat,num2str(i,'%u'));
end

% always create a non-parallel worker
obj.Data.SingleWorker = InitiatorController(sprintf(inputFileFormat,1));

% if parallel: create additional instances
if parallelWorkers > 0
    warning('off','all');
    obj.Data.ParallelWorker = WorkerObjWrapper(@()InitiatorController(sprintf(inputFileFormat,labindex+1)), {});
    warning('on','all');
end

obj.showMessage(sprintf('Created %u Initiator instance(s) (%.2fs)',numWorkers,toc(tid)));
end
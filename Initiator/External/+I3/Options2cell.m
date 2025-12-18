function inputList = Options2cell(inputs)
%OPTIONS2CELL Converts an options struct to a cell array (like varagin)

keys = fieldnames(inputs);
n = 2*length(keys);
inputList = cell(1, n);
k = 0;
for i = 1:2:n-1
    k = k + 1;
    inputList{i} = keys{k};
    inputList{i+1} = inputs.(keys{k});
end
end


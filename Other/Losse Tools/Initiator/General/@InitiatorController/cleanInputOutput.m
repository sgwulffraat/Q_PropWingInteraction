function cleanInputOutput(obj,input,output)
%CLEANINPUTOUTPUT Cleans the input and output from the XML file

if ~exist('input','var')
    input = true;
end
if ~exist('output','var')
    output = true;
end

h = tixiOpenDocument(obj.XMLFile);

if input && tixiCheckElement(h,'//moduleInputs')
    tixiRemoveElement(h,'//moduleInputs');
end
if output && tixiCheckElement(h,'//moduleResults')
    tixiRemoveElement(h,'//moduleResults');
end

tixiSaveDocument(h,obj.XMLFile);
tixiCloseDocument(h);

end


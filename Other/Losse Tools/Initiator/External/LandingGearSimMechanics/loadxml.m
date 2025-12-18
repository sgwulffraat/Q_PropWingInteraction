function [ AC ] = loadxml(xmlfile)
%LOADXML Loads gear parameters from xml
%   Loads the landing gear design parameters from an Initiator xml output file
%   
%   This function uses XPath, more info can be found here:
%   http://blogs.mathworks.com/community/2010/11/01/xml-and-matlab-navigating-a-tree/

docNode = xmlread(xmlfile);

% get the xpath mechanism into the workspace
import javax.xml.xpath.*
factory = XPathFactory.newInstance;
xpath = factory.newXPath;

moduleInputPath = 'initiator/moduleInputs/input/';
mainModuleResultPath = 'initiator/moduleResults/result/MainGear';
noseModuleResultPath = 'initiator/moduleResults/result/NoseGear';
XMLpaths = {
            [moduleInputPath 'WeightResults/Total/MRM']
            [moduleInputPath 'WeightResults/Total/MLM']
            [moduleInputPath 'NumStruts']
            [moduleInputPath 'ApproachSpeed']
            mainModuleResultPath
            noseModuleResultPath
            };


% create an empty ac object
AC = ac();
WingGear = gear();
FuseGear = gear();
NoseGear = gear();
% compile and evaluate the XPath Expression
for i = 1:size(XMLpaths,1)
  expression = xpath.compile( XMLpaths(i) );
  node = expression.evaluate(docNode, XPathConstants.NODE);

  nodeList = node.getChildNodes();
  if nodeList.getLength() > 1
    for j = 0:nodeList.getLength()-1
      if nodeList.item(j).getNodeType == 1 % ignore newline empty entries
        nodeItem = nodeList.item(j);

        PropertyName = char(nodeList.item(j).getNodeName);
        PropertyValue = nodeItem.getFirstChild().getNodeValue();
        if ~isempty(PropertyValue) && isnumeric(str2num(PropertyValue))
          PropertyValue = str2num(PropertyValue);
        end

        [match, nomatch] = regexp(PropertyName,'WingBogie','match','split');
        [match2, nomatch2] = regexp(PropertyName,'FuseBogie','match','split');
        match3 = regexpi(XMLpaths(i),'NoseGear');
        if ~isempty(match)
          PropertyName = nomatch{2};
          obj = WingGear;
        elseif ~isempty(match2)
          PropertyName = nomatch2{2};
          obj = FuseGear;
        elseif match3{1}
          obj = NoseGear;
        else
          obj = AC;
        end
        
        if ~isempty(get(obj,PropertyName))
          set(obj, PropertyName, cell2mat([get(obj,PropertyName) {PropertyValue}]));
        else
          set(obj, PropertyName, PropertyValue);
        end
      end
    end
  else  
    PropertyName = char(node.getNodeName);
    PropertyValue = str2num(node.getTextContent);
    
    set(AC, PropertyName, PropertyValue)
  end
end

set(AC, 'WingGear', WingGear)
set(AC, 'FuseGear', FuseGear)
set(AC, 'NoseGear', NoseGear)

end
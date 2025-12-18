function check(self)
if self.mIsChecked
    return
end
[nElementsUB,nUpperBooms] = size(self.UpperBoomAreas);
[nElementsLB,nLowerBooms] = size(self.LowerBoomAreas);
[nElementsUS,nUpperSkins] = size(self.UpperSkinThicknesses);
[nElementsLS,nLowerSkins] = size(self.LowerSkinThicknesses);
nElementsFS = numel(self.FrontSparThickness);
nElementsRS = numel(self.RearSparThickness);

if ~isequal(nElementsUB,nElementsLB,nElementsUS,nElementsLS,nElementsFS,nElementsRS)
    error('Input not consistent, check number of rows.');
end

if nUpperBooms-1 ~= nUpperSkins
    error('Inconsistent number of upper booms and skins.');
end

if nLowerBooms-1 ~= nLowerSkins
    error('Inconsistent number of lower booms and skins.');
end

self.mIsChecked = true;
end
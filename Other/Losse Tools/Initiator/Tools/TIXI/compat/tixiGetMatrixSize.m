function [nRows,nCols] = tixiGetMatrixSize(handle, xpath)

nRows = tixiGetNamedChildrenCount(handle,xpath,'r');
nCols = tixiGetNamedChildrenCount(handle,[xpath '/r[1]'],'c');

end


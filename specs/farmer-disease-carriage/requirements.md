# Farmer disease carriage requirements

1. Each successfully completed action on an actively diseased crop offers a fresh pickup chance. Healthy crops cannot cause pickup. Failed or cancelled actions do not roll.
2. The farmer carries at most one disease per crop type and can carry diseases for multiple crop types simultaneously. A successful pickup replaces the previously carried disease for that crop type.
3. Completing an action on another plot with an eligible crop offers a transmission chance for the disease carried for that crop type. Both success and failure must be possible. A successful roll exposes the crop, and infection begins when the next turn starts. Exposure follows a moved crop and is discarded if the crop is removed or harvested.
4. Carriage persists across turns and successful transmission. Cleaning is a separate feature.
5. Pickup and transmission each use a fictional gameplay probability of 25%. Report successful pickup and transmission in the action status.

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property var currentPopoutsByScreen: ({})
    property var currentPopoutTriggers: ({})

    signal popoutOpening
    signal popoutChanged

    function isPopoutValid(popout) {
        if (!popout)
            return false;
        try {
            return typeof popout.close === 'function' || popout.dashVisible !== undefined || popout.notificationHistoryVisible !== undefined;
        } catch (e) {
            return false;
        }
    }

    function closePopout(popout) {
        if (!isPopoutValid(popout))
            return false;
        if (popout.dashVisible !== undefined) {
            popout.dashVisible = false;
        } else if (popout.notificationHistoryVisible !== undefined) {
            popout.notificationHistoryVisible = false;
        } else {
            popout.close();
        }
        return true;
    }

    function showPopout(popout) {
        if (!popout || !popout.screen)
            return;
        popoutOpening();

        const screenName = popout.screen.name;

        for (const otherScreenName in currentPopoutsByScreen) {
            const otherPopout = currentPopoutsByScreen[otherScreenName];
            if (!otherPopout || otherPopout === popout)
                continue;
            if (!closePopout(otherPopout))
                currentPopoutsByScreen[otherScreenName] = null;
        }

        currentPopoutsByScreen[screenName] = popout;
        popoutChanged();
        ModalManager.closeAllModalsExcept(null);
    }

    function hidePopout(popout) {
        if (!isPopoutValid(popout) || !popout.screen)
            return;
        const screenName = popout.screen.name;
        if (currentPopoutsByScreen[screenName] === popout) {
            currentPopoutsByScreen[screenName] = null;
            currentPopoutTriggers[screenName] = null;
            popoutChanged();
        }
    }

    function closeAllPopouts() {
        for (const screenName in currentPopoutsByScreen) {
            const popout = currentPopoutsByScreen[screenName];
            if (!popout)
                continue;
            closePopout(popout);
        }
        currentPopoutsByScreen = {};
    }

    function getActivePopout(screen) {
        if (!screen)
            return null;
        const popout = currentPopoutsByScreen[screen.name];
        if (popout && !isPopoutValid(popout)) {
            currentPopoutsByScreen[screen.name] = null;
            currentPopoutTriggers[screen.name] = null;
            return null;
        }
        return popout || null;
    }

    function requestPopout(popout, tabIndex, triggerSource) {
        if (!popout || !popout.screen)
            return;
        const screenName = popout.screen.name;
        const currentPopout = currentPopoutsByScreen[screenName];
        const triggerId = triggerSource !== undefined ? triggerSource : tabIndex;

        const willOpen = !(currentPopout === popout && popout.shouldBeVisible && triggerId !== undefined && currentPopoutTriggers[screenName] === triggerId);
        if (willOpen) {
            popoutOpening();
        }

        let movedFromOtherScreen = false;
        for (const otherScreenName in currentPopoutsByScreen) {
            if (otherScreenName === screenName)
                continue;
            const otherPopout = currentPopoutsByScreen[otherScreenName];
            if (!otherPopout)
                continue;

            if (otherPopout === popout) {
                movedFromOtherScreen = true;
                currentPopoutsByScreen[otherScreenName] = null;
                currentPopoutTriggers[otherScreenName] = null;
                continue;
            }

            if (!closePopout(otherPopout))
                currentPopoutsByScreen[otherScreenName] = null;
        }

        if (currentPopout && currentPopout !== popout) {
            if (!closePopout(currentPopout)) {
                currentPopoutsByScreen[screenName] = null;
                currentPopoutTriggers[screenName] = null;
            }
        }

        if (currentPopout === popout && popout.shouldBeVisible && !movedFromOtherScreen) {
            if (triggerId !== undefined && currentPopoutTriggers[screenName] === triggerId) {
                if (popout.dashVisible !== undefined) {
                    popout.dashVisible = false;
                } else if (popout.notificationHistoryVisible !== undefined) {
                    popout.notificationHistoryVisible = false;
                } else {
                    popout.close();
                }
                return;
            }

            if (triggerId === undefined) {
                if (popout.dashVisible !== undefined) {
                    popout.dashVisible = false;
                } else if (popout.notificationHistoryVisible !== undefined) {
                    popout.notificationHistoryVisible = false;
                } else {
                    popout.close();
                }
                return;
            }

            if (tabIndex !== undefined && popout.currentTabIndex !== undefined) {
                popout.currentTabIndex = tabIndex;
            }
            currentPopoutTriggers[screenName] = triggerId;
            return;
        }

        currentPopoutTriggers[screenName] = triggerId;
        currentPopoutsByScreen[screenName] = popout;
        popoutChanged();

        if (tabIndex !== undefined && popout.currentTabIndex !== undefined) {
            popout.currentTabIndex = tabIndex;
        }

        if (currentPopout !== popout) {
            ModalManager.closeAllModalsExcept(null);
        }

        if (movedFromOtherScreen) {
            popout.open();
        } else {
            if (popout.dashVisible !== undefined) {
                popout.dashVisible = true;
            } else if (popout.notificationHistoryVisible !== undefined) {
                popout.notificationHistoryVisible = true;
            } else {
                popout.open();
            }
        }
    }
}

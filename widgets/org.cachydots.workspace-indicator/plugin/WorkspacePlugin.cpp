// SPDX-License-Identifier: GPL-3.0-or-later
#include "WorkspaceInfo.h"

#include <QQmlExtensionPlugin>
#include <qqml.h>

class CachyWorkspacePlugin final : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)

public:
    void registerTypes(const char *uri) override
    {
        qmlRegisterType<WorkspaceInfo>(uri, 1, 0, "WorkspaceInfo");
    }
};

#include "WorkspacePlugin.moc"

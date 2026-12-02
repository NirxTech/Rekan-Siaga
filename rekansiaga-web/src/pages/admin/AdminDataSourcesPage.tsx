import { ResourceModulesPage } from '../../features/admin/RemoteResourcePage'
import { OfficialSourceHealth } from '../../features/officialData/OfficialSourceHealth'
export function AdminDataSourcesPage() { return <><OfficialSourceHealth/><ResourceModulesPage names={['sources', 'sync']}/></> }
